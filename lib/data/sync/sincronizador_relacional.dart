import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../local/database/base_de_datos.dart';
import 'aplicar_lote_relacional.dart';

class SincronizadorRelacional {
  SincronizadorRelacional(
    this.bd,
    this.url, {
    this.token = '',
    this.directorioFotos,
  });
  final BaseDeDatos bd;
  final String url;
  final String token;
  final Directory? directorioFotos;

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

  Future<Map<String, List<Map<String, Object?>>>> _instantanea() async {
    final resultado = <String, List<Map<String, Object?>>>{};
    for (final entrada in esquema.entries) {
      final (id, campos) = entrada.value;
      final filas = await bd.customSelect('SELECT * FROM ${entrada.key}').get();
      final items = <Map<String, Object?>>[];
      for (final fila in filas) {
        final raw = fila.data;
        final item = <String, Object?>{
          'id': raw[id],
          'updated_at_ms': (raw['fecha_actualizacion'] as int) ~/ 1000,
          'is_deleted': raw['fecha_eliminacion'] != null,
        };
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

  bool _iguales(Map<String, Object?> a, Map<String, Object?> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  Future<int> sincronizar() async {
    final base = Uri.parse(url.trim().replaceFirst(RegExp(r'/+$'), ''));
    if (!['http', 'https'].contains(base.scheme) || base.host.isEmpty) {
      throw const FormatException('Dirección de API inválida.');
    }
    if (kReleaseMode && base.scheme != 'https') {
      throw const FormatException('La sincronización requiere HTTPS.');
    }
    final enviados = await bd.transaction(_instantanea);
    final cliente = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await cliente
          .postUrl(Uri.parse('$base/push'))
          .timeout(const Duration(seconds: 10));
      if (token.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(enviados));
      final respuesta = await req.close().timeout(const Duration(seconds: 15));
      final texto = await respuesta
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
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
        final archivo = File(
          '${version.path}${Platform.pathSeparator}foto',
        );
        await archivo.writeAsBytes(bytes, flush: true);
        fotos[id] = archivo.path;
      }
      try {
        await aplicarLoteRelacional(bd, remoto, rutasFotos: fotos);
      } finally {
        for (final entrada in fotos.entries) {
          final fila = await bd.customSelect(
            'SELECT ruta_local FROM evidencias_fotograficas WHERE id_evidencia = ?',
            variables: [Variable.withString(entrada.key)],
          ).getSingleOrNull();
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
          for (final enviado in enviados[tabla]!) {
            final id = enviado['id'];
            final a = local[id];
            final b = central[id];
            if (id is String &&
                a != null &&
                b != null &&
                _iguales(enviado, a) &&
                _iguales(enviado, b)) {
              await bd.customUpdate(
                'UPDATE $tabla SET estado_sync = ? WHERE $idCol = ?',
                variables: [
                  Variable.withString('sincronizado'),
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
