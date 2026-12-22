import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../local/database/base_de_datos.dart';
import 'aplicar_lote_relacional.dart';
import 'ambito_local_sync.dart';

class SincronizadorRelacional {
  SincronizadorRelacional(
    this.bd,
    this.url, {
    this.token = '',
    this.finca,
    this.directorioFotos,
  });
  final BaseDeDatos bd;
  final String url;
  final String token;
  final String? finca;
  final Directory? directorioFotos;

  void _autorizar(HttpClientRequest req) {
    if (token.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (finca != null) {
      req.headers.set('X-Finca-Id', finca!.trim());
    }
    req.followRedirects = false;
  }

  Future<bool> _vincularAmbito(HttpClient cliente, Uri base) async {
    final req = await cliente
        .getUrl(Uri.parse('$base/contexto'))
        .timeout(const Duration(seconds: 10));
    _autorizar(req);
    final respuesta = await req.close().timeout(const Duration(seconds: 15));
    final texto = await respuesta
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 15));
    if (respuesta.statusCode != 200) {
      throw const FormatException(
        'La credencial no tiene acceso a la finca elegida.',
      );
    }
    final contexto = jsonDecode(texto);
    if (contexto is! Map ||
        contexto['usuario'] is! String ||
        contexto['finca'] != finca!.trim().toLowerCase() ||
        contexto['puedeEscribir'] is! bool) {
      throw const FormatException(
        'El servidor no confirmó la cuenta y finca seleccionadas.',
      );
    }
    await vincularAmbitoLocal(
      bd,
      servidor: base.toString(),
      usuario: contexto['usuario'] as String,
      finca: contexto['finca'] as String,
    );
    return contexto['puedeEscribir'] as bool;
  }

  static const esquema = <String, (String, List<String>)>{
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
  static const fechas = {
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

  Future<Map<String, List<Map<String, Object?>>>> _instantanea({
    bool soloPendientes = false,
  }) async {
    final resultado = <String, List<Map<String, Object?>>>{};
    final conMovimientosPendientes = soloPendientes
        ? (await bd
                  .customSelect(
                    "SELECT DISTINCT id_animal FROM movimientos_inventario WHERE estado_sync <> 'sincronizado'",
                  )
                  .get())
              .map((r) => r.read<String>('id_animal'))
              .toSet()
        : <String>{};
    for (final entrada in esquema.entries) {
      final (id, campos) = entrada.value;
      final condicion = finca == null
          ? null
          : switch (entrada.key) {
              'fincas' => 'id_finca = ?',
              'asignaciones_finca' => 'id_finca = ?',
              'animales' => 'id_finca_actual = ?',
              'movimientos_inventario' => 'id_animal IN (SELECT id_animal FROM animales WHERE id_finca_actual = ?)',
              'eventos_reproductivos' ||
              'jornadas_sanitarias' ||
              'ordenos' => 'id_finca = ?',
              'atenciones_animal' => 'id_jornada IN (SELECT id_jornada FROM jornadas_sanitarias WHERE id_finca = ?)',
              'evidencias_fotograficas' =>
                'id_animal IN (SELECT id_animal FROM animales WHERE id_finca_actual = ?) '
                    'OR id_atencion IN (SELECT a.id_atencion FROM atenciones_animal a '
                    'JOIN jornadas_sanitarias j ON j.id_jornada = a.id_jornada WHERE j.id_finca = ?)',
              _ => null,
            };
      final variables = condicion == null
          ? <Variable>[]
          : [
              Variable.withString(finca!.trim()),
              if (entrada.key == 'evidencias_fotograficas')
                Variable.withString(finca!.trim()),
            ];
      final filas = await bd
          .customSelect(
            'SELECT * FROM ${entrada.key}${condicion == null ? '' : ' WHERE $condicion'}',
            variables: variables,
          )
          .get();
      final items = <Map<String, Object?>>[];
      for (final fila in filas) {
        final raw = fila.data;
        if (soloPendientes &&
            entrada.key == 'animales' &&
            raw['estado_sync'] == 'sincronizado' &&
            !conMovimientosPendientes.contains(raw[id])) {
          continue;
        }
        if (soloPendientes &&
            entrada.key == 'movimientos_inventario' &&
            raw['estado_sync'] == 'sincronizado') {
          continue;
        }
        if (soloPendientes &&
            entrada.key == 'animales' &&
            raw['estado_sync'] == 'enConflicto') {
          throw const FormatException(
            'Revisa las fichas con conflictos antes de sincronizar.',
          );
        }
        final item = <String, Object?>{
          'id': raw[id],
          'updated_at_ms': (raw['fecha_actualizacion'] as int) ~/ 1000,
          'is_deleted': raw['fecha_eliminacion'] != null,
        };
        if (entrada.key == 'animales') {
          item['version_base'] = raw['version_servidor'];
        }
        for (final campo in campos) {
          final valor = raw[campo];
          item[fechas.contains(campo)
              ? '${campo}_ms'
              : campo] = fechas.contains(campo) && valor != null
              ? DateTime.parse(valor as String).millisecondsSinceEpoch
              : valor;
        }
        if (entrada.key == 'evidencias_fotograficas') {
          if (item['is_deleted'] == true) {
            item['contenido_base64'] = null;
          } else {
            final ruta = raw['ruta_local'];
            if (ruta is! String || ruta.isEmpty) {
              throw StateError(
                'La fotografía no está disponible en este dispositivo.',
              );
            }
            final archivo = File(ruta);
            if (!await archivo.exists() ||
                await archivo.length() > 5 * 1024 * 1024) {
              throw StateError('La fotografía no existe o supera 5 MB.');
            }
            item['contenido_base64'] = base64Encode(
              await archivo.readAsBytes(),
            );
          }
        }
        items.add(item);
      }
      resultado[entrada.key] = items;
    }
    return resultado;
  }

  bool _iguales(
    Map<String, Object?> a,
    Map<String, Object?> b, {
    bool omitirFecha = false,
  }) => a.entries
      .where(
        (e) =>
            e.key != 'version_base' &&
            e.key != 'version' &&
            (!omitirFecha || e.key != 'updated_at_ms'),
      )
      .every((e) => b[e.key] == e.value);

  Future<void> _descargarConflictos(
    HttpClient cliente,
    Uri base,
    Set<String> ids,
  ) async {
    final pull = await cliente
        .getUrl(Uri.parse('$base/pull'))
        .timeout(const Duration(seconds: 10));
    _autorizar(pull);
    final respuesta = await pull.close().timeout(const Duration(seconds: 15));
    if (respuesta.statusCode != 200) {
      throw HttpException('API: ${respuesta.statusCode}');
    }
    final texto = await respuesta
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 15));
    final datos = jsonDecode(texto) as Map<String, dynamic>;
    await bd.transaction(() async {
      for (final remoto
          in (datos['animales'] as List).cast<Map<String, dynamic>>()) {
        final id = remoto['id'];
        final version = remoto['version'];
        if (id is! String || version is! int) {
          throw const FormatException('Versión remota inválida.');
        }
        if (!ids.contains(id)) continue;
        final movimientos = (datos['movimientos_inventario'] as List)
            .cast<Map<String, dynamic>>()
            .where((m) => m['id_animal'] == id)
            .toList();
        final idsFincas = {
          remoto['id_finca_actual'],
          for (final m in movimientos) ...[
            m['id_finca_origen'],
            m['id_finca_destino'],
          ],
        };
        final idsUsuarios = {
          for (final m in movimientos) m['id_usuario_responsable'],
        };
        await bd.customStatement(
          'INSERT OR REPLACE INTO conflictos_animales (id_animal, version_remota, copia_remota, creada_en) VALUES (?, ?, ?, ?)',
          [
            id,
            version,
            jsonEncode(remoto),
            DateTime.now().toUtc().microsecondsSinceEpoch,
          ],
        );
        await bd.customStatement(
          'INSERT OR REPLACE INTO historial_remoto_conflicto (id_animal, movimientos, fincas, usuarios) VALUES (?, ?, ?, ?)',
          [
            id,
            jsonEncode(movimientos),
            jsonEncode(
              (datos['fincas'] as List)
                  .where((f) => idsFincas.contains(f['id']))
                  .toList(),
            ),
            jsonEncode(
              (datos['usuarios'] as List)
                  .where((u) => idsUsuarios.contains(u['id']))
                  .toList(),
            ),
          ],
        );
        await (bd.update(bd.animales)..where((a) => a.idAnimal.equals(id)))
            .write(const AnimalesCompanion(estadoSync: Value('enConflicto')));
      }
    });
  }

  Future<int> sincronizar() async {
    final base = Uri.parse(url.trim().replaceFirst(RegExp(r'/+$'), ''));
    if (!['http', 'https'].contains(base.scheme) || base.host.isEmpty) {
      throw const FormatException('Dirección de API inválida.');
    }
    if (kReleaseMode && base.scheme != 'https') {
      throw const FormatException('La sincronización requiere HTTPS.');
    }
    if (finca != null &&
        !RegExp(r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
            .hasMatch(finca!.trim())) {
      throw const FormatException(
        'Indica el UUID de la finca que te asignaron.',
      );
    }
    SecurityContext? contexto;
    if (const bool.fromEnvironment('DEMO_LOCAL') &&
        base.scheme == 'https' &&
        base.host == 'localhost') {
      contexto = SecurityContext();
      final certificado = await rootBundle.load('assets/demo_local_cert.pem');
      contexto.setTrustedCertificatesBytes(certificado.buffer.asUint8List());
    }
    final cliente = HttpClient(context: contexto)
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final escribir = finca == null || await _vincularAmbito(cliente, base);
      final abiertos = await bd
          .customSelect('SELECT id_animal FROM conflictos_animales')
          .get();
      if (abiertos.isNotEmpty) {
        await _descargarConflictos(
          cliente,
          base,
          abiertos.map((r) => r.read<String>('id_animal')).toSet(),
        );
        throw const FormatException(
          'Revisa las fichas con conflictos antes de sincronizar.',
        );
      }
      final enviados = !escribir
          ? <String, List<Map<String, Object?>>>{}
          : await bd.transaction(() => _instantanea(soloPendientes: true));
      final catalogosLocales = {
        for (final tabla in ['fincas', 'usuarios', 'asignaciones_finca'])
          tabla: enviados[tabla] ?? <Map<String, Object?>>[],
      };
      if (finca != null) {
        enviados.remove('fincas');
        enviados.remove('usuarios');
        enviados.remove('asignaciones_finca');
      }
      final req = await cliente
          .openUrl(
            escribir ? 'POST' : 'GET',
            Uri.parse('$base/${escribir ? 'push' : 'pull'}'),
          )
          .timeout(const Duration(seconds: 10));
      _autorizar(req);
      if (escribir) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(enviados));
      }
      final respuesta = await req.close().timeout(const Duration(seconds: 15));
      final texto = await respuesta
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
      if (respuesta.statusCode == 409) {
        final error = jsonDecode(texto);
        if (error is! Map ||
            error['codigo'] != 'conflicto_animal' ||
            error['id'] is! String) {
          throw HttpException('Conflicto desconocido en la API.');
        }
        await _descargarConflictos(cliente, base, {error['id'] as String});
        throw const FormatException(
          'Hay cambios en conflicto. Revisa las fichas señaladas antes de sincronizar.',
        );
      }
      if (respuesta.statusCode != 200) {
        throw HttpException('API: ${respuesta.statusCode}');
      }
      final json = jsonDecode(texto);
      if (json is! Map<String, dynamic> || json.length != esquema.length) {
        throw const FormatException('Respuesta relacional incompleta.');
      }
      final remoto = <String, List<Map<String, Object?>>>{};
      for (final tabla in esquema.keys) {
        final lista = json[tabla];
        if (lista is! List) {
          throw const FormatException('Tabla remota inválida.');
        }
        remoto[tabla] = lista
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
      }
      if (finca != null &&
          catalogosLocales.values.any((filas) => filas.isNotEmpty)) {
        await bd.transaction(() async {
          final actuales = await _instantanea();
          for (final entrada in catalogosLocales.entries) {
            final tabla = entrada.key;
            final (idCol, _) = esquema[tabla]!;
            final locales = {
              for (final fila in actuales[tabla]!) fila['id']: fila,
            };
            final centrales = {
              for (final fila in remoto[tabla]!) fila['id']: fila,
            };
            for (final anterior in entrada.value) {
              final id = anterior['id'];
              final local = locales[id];
              final central = centrales[id];
              if (id is! String ||
                  local == null ||
                  central == null ||
                  !_iguales(anterior, local) ||
                  !_iguales(local, central, omitirFecha: true) ||
                  central['updated_at_ms'] is! int ||
                  (central['updated_at_ms'] as int) <= 0) {
                continue;
              }
              await bd.customUpdate(
                'UPDATE $tabla SET estado_sync = ?, fecha_actualizacion = ? WHERE $idCol = ? AND estado_sync <> \'sincronizado\'',
                variables: [
                  Variable.withString('sincronizado'),
                  Variable.withInt((central['updated_at_ms'] as int) * 1000),
                  Variable.withString(id),
                ],
                updates: {
                  bd.allTables.firstWhere((t) => t.actualTableName == tabla),
                },
              );
            }
          }
        });
      }
      final fotos = <String, String>{};
      for (final foto in remoto['evidencias_fotograficas']!) {
        final id = foto['id'];
        final ms = foto['updated_at_ms'];
        if (id is! String ||
            !RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id) ||
            ms is! int ||
            ms <= 0 ||
            foto['is_deleted'] is! bool) {
          throw const FormatException('Metadatos de fotografía inválidos.');
        }
        final meta = await bd
            .customSelect(
              'SELECT updated_at_ms FROM sync_metadata WHERE entity_type = ? AND entity_id = ?',
              variables: [
                Variable.withString('evidencias_fotograficas'),
                Variable.withString(id),
              ],
            )
            .getSingleOrNull();
        if (meta != null && meta.read<int>('updated_at_ms') >= ms) continue;
        if (foto['is_deleted'] == true) continue;
        final contenido = foto['contenido_base64'];
        if (contenido is! String || contenido.length > 7 * 1024 * 1024) {
          throw const FormatException(
            'Fotografía inválida o demasiado grande.',
          );
        }
        final bytes = base64Decode(contenido);
        if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
          throw const FormatException(
            'Fotografía inválida o demasiado grande.',
          );
        }
        final raiz = directorioFotos ?? await getApplicationSupportDirectory();
        final directorio = Directory(
          '${raiz.path}${Platform.pathSeparator}fotos_sync',
        );
        await directorio.create(recursive: true);
        final version = await directorio.createTemp('${id}_$ms-');
        final archivo = File('${version.path}${Platform.pathSeparator}foto');
        await archivo.writeAsBytes(bytes, flush: true);
        fotos[id] = archivo.path;
      }
      try {
        await aplicarLoteRelacional(bd, remoto, rutasFotos: fotos);
      } finally {
        for (final entrada in fotos.entries) {
          final fila = await bd
              .customSelect(
                'SELECT ruta_local FROM evidencias_fotograficas WHERE id_evidencia = ?',
                variables: [Variable.withString(entrada.key)],
              )
              .getSingleOrNull();
          if (fila?.readNullable<String>('ruta_local') != entrada.value) {
            final archivo = File(entrada.value);
            if (await archivo.exists()) await archivo.delete();
            if (await archivo.parent.exists()) await archivo.parent.delete();
          }
        }
      }
      // Una confirmación solo se aplica si tanto el servidor como la versión
      // actual del dispositivo coinciden exactamente con la versión enviada.
      await bd.transaction(() async {
        final actuales = await _instantanea();
        for (final tabla in esquema.keys) {
          final (idCol, _) = esquema[tabla]!;
          final central = {for (final r in remoto[tabla]!) r['id']: r};
          final local = {for (final r in actuales[tabla]!) r['id']: r};
          for (final enviado
              in enviados[tabla] ?? const <Map<String, Object?>>[]) {
            final id = enviado['id'];
            final a = local[id];
            final b = central[id];
            if (id is String &&
                a != null &&
                b != null &&
                _iguales(enviado, a) &&
                _iguales(
                  enviado,
                  b,
                  omitirFecha: tabla == 'movimientos_inventario',
                )) {
              if (tabla == 'animales' && b['version'] is! int) {
                throw const FormatException('Falta la versión del animal.');
              }
              await bd.customUpdate(
                tabla == 'animales'
                    ? 'UPDATE $tabla SET estado_sync = ?, version_servidor = ? WHERE $idCol = ?'
                    : tabla == 'movimientos_inventario'
                    ? 'UPDATE $tabla SET estado_sync = ?, fecha_actualizacion = ? WHERE $idCol = ?'
                    : 'UPDATE $tabla SET estado_sync = ? WHERE $idCol = ?',
                variables: [
                  Variable.withString('sincronizado'),
                  if (tabla == 'animales')
                    Variable.withInt(b['version'] as int),
                  if (tabla == 'movimientos_inventario')
                    Variable.withInt((b['updated_at_ms'] as int) * 1000),
                  Variable.withString(id),
                ],
                updates: {
                  bd.allTables.firstWhere((t) => t.actualTableName == tabla),
                },
              );
            }
          }
        }
      });
      return enviados.values.fold<int>(0, (total, rows) => total + rows.length);
    } finally {
      cliente.close(force: true);
    }
  }
}
