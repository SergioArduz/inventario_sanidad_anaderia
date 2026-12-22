import 'package:drift/drift.dart';

import '../local/database/base_de_datos.dart';
import 'validacion_lote_relacional.dart';

/// Aplica una instantánea completa de prueba de forma atómica en SQLite.
/// No realiza llamadas de red ni confirma cambios pendientes enviados.
Future<void> aplicarLoteRelacional(
  BaseDeDatos bd,
  Map<String, List<Map<String, Object?>>> lote, {
  Map<String, String> rutasFotos = const {},
  Map<String, Set<String>> filasResueltas = const {},
}) async {
  const columnas = <String, (String, List<String>)>{
    'fincas': ('id_finca', ['nombre', 'municipio', 'comunidad', 'descripcion']),
    'usuarios': (
      'id_usuario',
      ['nombre', 'apellido', 'telefono', 'estado', 'rol_general'],
    ),
    'asignaciones_finca': (
      'id_asignacion',
      ['id_finca', 'id_usuario', 'rol_en_finca', 'fecha_asignacion', 'estado'],
    ),
    'animales': (
      'id_animal',
      [
        'id_finca_actual',
        'id_parto_origen',
        'codigo_interno',
        'nombre',
        'arete',
        'sexo',
        'categoria',
        'fecha_nacimiento',
        'precision_fecha_nacimiento',
      ],
    ),
    'eventos_reproductivos': (
      'id_evento',
      [
        'id_hembra',
        'id_finca',
        'id_usuario_responsable',
        'tipo_evento',
        'fecha_evento',
        'precision_fecha',
        'fecha_probable_parto',
        'observaciones',
      ],
    ),
    'movimientos_inventario': (
      'id_movimiento',
      [
        'id_animal',
        'id_finca_origen',
        'id_finca_destino',
        'id_usuario_responsable',
        'tipo_movimiento',
        'fecha_movimiento',
        'observaciones',
      ],
    ),
    'jornadas_sanitarias': (
      'id_jornada',
      [
        'id_finca',
        'id_usuario_responsable',
        'tipo_atencion',
        'fecha_jornada',
        'motivo',
        'observaciones',
      ],
    ),
    'atenciones_animal': (
      'id_atencion',
      [
        'id_jornada',
        'id_animal',
        'estado_atencion',
        'fecha_realizacion',
        'producto',
        'responsable_aplicacion',
        'fecha_proxima_indicada',
        'observaciones',
      ],
    ),
    'ordenos': (
      'id_ordeno',
      [
        'id_vaca',
        'id_finca',
        'id_usuario_responsable',
        'fecha',
        'turno',
        'litros',
        'observaciones',
      ],
    ),
    'evidencias_fotograficas': (
      'id_evidencia',
      ['id_animal', 'id_atencion', 'fecha_captura', 'descripcion'],
    ),
  };
  const fechas = {
    'fecha_asignacion',
    'fecha_nacimiento',
    'fecha_evento',
    'fecha_probable_parto',
    'fecha_movimiento',
    'fecha_jornada',
    'fecha_realizacion',
    'fecha_proxima_indicada',
    'fecha',
    'fecha_captura',
  };
  if (lote.keys.any((k) => !columnas.containsKey(k))) {
    throw const FormatException('Tabla remota desconocida.');
  }
  await bd.transaction(() async {
    await bd.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final entrada in columnas.entries) {
      final tabla = entrada.key;
      final (clave, campos) = entrada.value;
      for (final fila in lote[tabla] ?? <Map<String, Object?>>[]) {
        final id = fila['id'];
        final ms = fila['updated_at_ms'];
        final eliminado = fila['is_deleted'];
        if (id is! String || ms is! int || ms <= 0 || eliminado is! bool) {
          throw const FormatException('Metadatos remotos inválidos.');
        }
        final meta = await bd
            .customSelect(
              'SELECT sync_status, updated_at_ms FROM sync_metadata WHERE entity_type = ? AND entity_id = ?',
              variables: [Variable.withString(tabla), Variable.withString(id)],
            )
            .getSingleOrNull();
        // Una edición pendiente debe conservarse independientemente del reloj
        // de los dispositivos. La confirmación se procesa tras comparar la
        // instantánea enviada con las versiones local y remota.
        final resuelta = filasResueltas[tabla]?.contains(id) ?? false;
        if (!resuelta &&
            meta != null &&
            meta.read<String>('sync_status') != 'SYNCED') {
          continue;
        }
        if (!resuelta &&
            tabla != 'animales' &&
            meta != null &&
            meta.read<String>('sync_status') == 'SYNCED' &&
            meta.read<int>('updated_at_ms') >= ms) {
          continue;
        }
        if (!resuelta && tabla == 'animales' && fila['version'] is int) {
          final local = await (bd.select(
            bd.animales,
          )..where((a) => a.idAnimal.equals(id))).getSingleOrNull();
          if (local?.versionServidor != null &&
              local!.versionServidor! >= (fila['version'] as int)) {
            continue;
          }
        }
        final nombres = [
          clave,
          ...campos,
          'estado_sync',
          'fecha_actualizacion',
          'fecha_eliminacion',
        ];
        final valores = <Object?>[id];
        for (final campo in campos) {
          final remoto = fechas.contains(campo) ? '${campo}_ms' : campo;
          if (!fila.containsKey(remoto)) {
            throw FormatException('Falta el campo $remoto.');
          }
          final valor = fila[remoto];
          if (fechas.contains(campo) && valor != null && valor is! int) {
            throw FormatException('Fecha inválida: $remoto.');
          }
          valores.add(
            fechas.contains(campo) && valor != null
                ? DateTime.fromMillisecondsSinceEpoch(
                    valor as int,
                    isUtc: true,
                  ).toIso8601String()
                : valor,
          );
        }
        if (tabla == 'evidencias_fotograficas') {
          final ruta = rutasFotos[id];
          if (!eliminado && ruta == null) {
            throw StateError('Falta el archivo de la fotografía.');
          }
          nombres.insert(nombres.length - 3, 'ruta_local');
          valores.add(ruta);
        }
        if (tabla == 'animales' && fila['version'] is int) {
          nombres.insert(nombres.length - 3, 'version_servidor');
          valores.add(fila['version']);
        }
        valores.addAll([
          'sincronizado',
          ms * 1000,
          eliminado ? ms * 1000 : null,
        ]);
        final asignaciones = nombres
            .skip(1)
            .map((n) => '$n = excluded.$n')
            .join(', ');
        await bd.customStatement(
          'INSERT INTO $tabla (${nombres.join(', ')}) VALUES (${List.filled(nombres.length, '?').join(', ')}) ON CONFLICT ($clave) DO UPDATE SET $asignaciones',
          valores,
        );
      }
    }
    await validarLoteRelacional(bd);
    final errores = await bd.customSelect('PRAGMA foreign_key_check').get();
    if (errores.isNotEmpty) {
      throw StateError('El lote contiene relaciones inexistentes.');
    }
    bd.notifyUpdates({
      TableUpdate.onTable(bd.fincas),
      TableUpdate.onTable(bd.usuarios),
      TableUpdate.onTable(bd.asignacionesFinca),
      TableUpdate.onTable(bd.animales),
      TableUpdate.onTable(bd.eventosReproductivos),
      TableUpdate.onTable(bd.movimientosInventario),
      TableUpdate.onTable(bd.jornadasSanitarias),
      TableUpdate.onTable(bd.atencionesAnimal),
      TableUpdate.onTable(bd.ordenos),
      TableUpdate.onTable(bd.evidenciasFotograficas),
    });
  });
}
