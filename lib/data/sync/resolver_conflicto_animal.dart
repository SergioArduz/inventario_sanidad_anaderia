import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../local/database/base_de_datos.dart';
import 'aplicar_lote_relacional.dart';

typedef FilaSync = Map<String, Object?>;

List<FilaSync> decodificarFilas(String json) => (jsonDecode(json) as List)
    .map((e) => Map<String, Object?>.from(e as Map))
    .toList();

Future<List<FilaSync>> movimientosParaRevision(
  BaseDeDatos bd,
  String id,
) async {
  final filas = await bd
      .customSelect(
        'SELECT * FROM movimientos_inventario WHERE id_animal = ? ORDER BY fecha_movimiento, id_movimiento',
        variables: [Variable.withString(id)],
      )
      .get();
  return filas
      .map(
        (fila) => {
          'id': fila.read<String>('id_movimiento'),
          'id_animal': id,
          'id_finca_origen': fila.data['id_finca_origen'],
          'id_finca_destino': fila.data['id_finca_destino'],
          'id_usuario_responsable': fila.data['id_usuario_responsable'],
          'tipo_movimiento': fila.data['tipo_movimiento'],
          'fecha_movimiento_ms': DateTime.parse(
            fila.read<String>('fecha_movimiento'),
          ).millisecondsSinceEpoch,
          'observaciones': fila.data['observaciones'],
          'updated_at_ms': fila.read<int>('fecha_actualizacion') ~/ 1000,
          'is_deleted': fila.data['fecha_eliminacion'] != null,
        },
      )
      .toList();
}

bool _mismoMovimiento(FilaSync a, FilaSync b) =>
    a.entries.every((e) => e.key == 'updated_at_ms' || e.value == b[e.key]);

bool difierenMovimientos(List<FilaSync> locales, List<FilaSync> remotos) {
  final vigentes = {
    for (final r in remotos.where((r) => r['is_deleted'] == false)) r['id']: r,
  };
  final propios = locales.where((r) => r['is_deleted'] == false);
  return propios.length != vigentes.length ||
      propios.any((m) {
        final remoto = vigentes[m['id']];
        return remoto == null || !_mismoMovimiento(m, remoto);
      });
}

Future<void> resolverConflictoAnimal(
  BaseDeDatos bd, {
  required String id,
  required int version,
  required String copiaRemota,
  required DateTime fechaLocal,
  required List<FilaSync> movimientosRevisados,
  required Set<String> seleccion,
}) => bd.transaction(() async {
  final variables = [Variable.withString(id)];
  final conflicto = await bd
      .customSelect(
        'SELECT * FROM conflictos_animales WHERE id_animal = ?',
        variables: variables,
      )
      .getSingleOrNull();
  final local = await bd
      .customSelect(
        'SELECT * FROM animales WHERE id_animal = ?',
        variables: variables,
      )
      .getSingle();
  final movimientos = await movimientosParaRevision(bd, id);
  if (conflicto == null ||
      conflicto.read<int>('version_remota') != version ||
      conflicto.read<String>('copia_remota') != copiaRemota ||
      local.read<String>('estado_sync') != 'enConflicto' ||
      local.read<int>('fecha_actualizacion') !=
          fechaLocal.microsecondsSinceEpoch ||
      jsonEncode(movimientos) != jsonEncode(movimientosRevisados)) {
    throw StateError(
      'La ficha o sus movimientos cambiaron. Vuelve a compararlos.',
    );
  }
  final remoto = Map<String, Object?>.from(jsonDecode(copiaRemota) as Map);
  final historial = await bd
      .customSelect(
        'SELECT * FROM historial_remoto_conflicto WHERE id_animal = ?',
        variables: variables,
      )
      .getSingleOrNull();
  final movRemotos = historial == null
      ? <FilaSync>[]
      : decodificarFilas(historial.read<String>('movimientos'));
  final elegirRemoto = seleccion.contains('historial_remoto');
  final elegirLocal = seleccion.contains('historial_local');
  final cambiaHistorial =
      remoto['id_finca_actual'] != local.data['id_finca_actual'] ||
      remoto['is_deleted'] != (local.data['fecha_eliminacion'] != null) ||
      (historial != null && difierenMovimientos(movimientos, movRemotos));
  if (cambiaHistorial && (historial == null || elegirRemoto == elegirLocal)) {
    throw StateError(
      'Selecciona el historial completo que corresponde al animal.',
    );
  }

  final centrales = {for (final m in movRemotos) m['id'] as String: m};
  final propios = {for (final m in movimientos) m['id'] as String: m};
  final corregidos = <FilaSync>[];
  final pendientes = <String>{};
  if (cambiaHistorial) {
    final elegidos = elegirRemoto ? centrales : propios;
    for (final clave in {...centrales.keys, ...propios.keys}) {
      final central = centrales[clave];
      final elegido = elegidos[clave];
      final base = elegido ?? (elegirRemoto ? propios[clave]! : central!);
      final fila = {
        ...base,
        'is_deleted': elegido == null || base['is_deleted'] == true,
      };
      if (central != null && _mismoMovimiento(fila, central)) {
        corregidos.add(central);
      } else {
        fila['updated_at_ms'] = math.max(
          DateTime.now().millisecondsSinceEpoch,
          math.max(
                central?['updated_at_ms'] as int? ?? 0,
                propios[clave]?['updated_at_ms'] as int? ?? 0,
              ) +
              1,
        );
        corregidos.add(fila);
        if (central != null || fila['is_deleted'] == false) {
          pendientes.add(clave);
        }
      }
    }
  }
  final ficha = <String, Object?>{
    ...remoto,
    'id_finca_actual': elegirRemoto
        ? remoto['id_finca_actual']
        : local.data['id_finca_actual'],
    'is_deleted': elegirRemoto
        ? remoto['is_deleted']
        : local.data['fecha_eliminacion'] != null,
    'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
  };
  for (final campo in [
    'codigo_interno',
    'nombre',
    'arete',
    'sexo',
    'categoria',
  ]) {
    if (!seleccion.contains(campo)) ficha[campo] = local.data[campo];
  }
  if (!seleccion.contains('nacimiento')) {
    final fecha = local.readNullable<String>('fecha_nacimiento');
    ficha['fecha_nacimiento_ms'] = fecha == null
        ? null
        : DateTime.parse(fecha).millisecondsSinceEpoch;
    ficha['precision_fecha_nacimiento'] =
        local.data['precision_fecha_nacimiento'];
    ficha['id_parto_origen'] = local.data['id_parto_origen'];
  }
  if (ficha['is_deleted'] == true) {
    final asociados = await bd.customSelect('''
      SELECT 1 FROM ordenos WHERE id_vaca = ? AND fecha_eliminacion IS NULL
      UNION ALL SELECT 1 FROM atenciones_animal WHERE id_animal = ? AND fecha_eliminacion IS NULL
      UNION ALL SELECT 1 FROM eventos_reproductivos WHERE id_hembra = ? AND fecha_eliminacion IS NULL
      UNION ALL SELECT 1 FROM evidencias_fotograficas WHERE id_animal = ? AND fecha_eliminacion IS NULL
      LIMIT 1
      ''', variables: List.filled(4, variables.single)).get();
    if (asociados.isNotEmpty ||
        corregidos.any((m) => m['is_deleted'] == false)) {
      throw StateError(
        'Una anulación de ingreso no puede dejar movimientos ni actividades vigentes.',
      );
    }
  }
  await aplicarLoteRelacional(
    bd,
    {
      'animales': [ficha],
      if (cambiaHistorial) ...{
        'fincas': decodificarFilas(historial!.read<String>('fincas')),
        'usuarios': decodificarFilas(historial.read<String>('usuarios')),
        'movimientos_inventario': corregidos,
      },
    },
    filasResueltas: {
      'animales': {id},
      'movimientos_inventario': corregidos
          .map((m) => m['id'] as String)
          .toSet(),
    },
  );
  if (pendientes.isNotEmpty) {
    await (bd.update(
      bd.movimientosInventario,
    )..where((m) => m.idMovimiento.isIn(pendientes))).write(
      const MovimientosInventarioCompanion(estadoSync: Value('pendiente')),
    );
  }
  await (bd.update(bd.animales)..where((a) => a.idAnimal.equals(id))).write(
    const AnimalesCompanion(estadoSync: Value('pendiente')),
  );
  await bd.customStatement(
    'INSERT INTO historial_conflictos_animales (id_animal, copia_local, copia_remota, eleccion, resuelta_en) VALUES (?, ?, ?, ?, ?)',
    [
      id,
      jsonEncode(local.data),
      copiaRemota,
      jsonEncode(seleccion.toList()),
      DateTime.now().microsecondsSinceEpoch,
    ],
  );
  await bd.customStatement(
    'INSERT INTO archivo_movimientos_conflicto (id_historial, movimientos_locales, instantanea_remota) VALUES (last_insert_rowid(), ?, ?)',
    [
      jsonEncode(movimientos),
      historial == null ? null : jsonEncode(historial.data),
    ],
  );
  await bd.customStatement(
    'DELETE FROM conflictos_animales WHERE id_animal = ?',
    [id],
  );
});
