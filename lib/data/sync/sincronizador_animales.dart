import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../domain/models/modelos_ganaderos.dart';
import '../local/database/base_de_datos.dart';

/// Sincroniza fichas que ya existen en este dispositivo. No importa historiales.
class SincronizadorAnimales {
  SincronizadorAnimales(this.bd, this.baseUrl);
  final BaseDeDatos bd;
  final String baseUrl;

  Future<ResultadoSync> sincronizar() async {
    final base = Uri.parse(baseUrl.trim().replaceFirst(RegExp(r'/+$'), ''));
    if (!['http', 'https'].contains(base.scheme) || base.host.isEmpty) {
      throw const FormatException('Indica una URL HTTP o HTTPS válida.');
    }
    final pendientes = await (bd.select(
      bd.animales,
    )..where((a) => a.estadoSync.isNotValue('sincronizado'))).get();
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      var omitidos = 0;
      if (pendientes.isNotEmpty) {
        final respuesta = await _solicitud(
          http,
          base,
          'push',
          'POST',
          pendientes.map(_jsonAnimal).toList(),
        );
        final versiones = _lista(respuesta);
        final enviados = {
          for (final animal in pendientes) animal.idAnimal: animal,
        };
        if (versiones.length != enviados.length ||
            versiones.map((e) => e['id']).toSet().length != enviados.length ||
            versiones.any((e) => !enviados.containsKey(e['id']))) {
          throw const FormatException(
            'La API no confirmó todos los animales enviados.',
          );
        }
        await bd.transaction(() async {
          for (final remoto in versiones) {
            final anterior = enviados[remoto['id']]!;
            final actual = await _obtener(anterior.idAnimal);
            if (actual == null ||
                actual.fechaActualizacion != anterior.fechaActualizacion ||
                actual.estadoSync != anterior.estadoSync) {
              continue;
            }
            if (!await _aplicar(actual, remoto)) omitidos++;
          }
        });
      }
      // Se pide el conjunto completo: evita perder registros con timestamps iguales
      // o relojes adelantados. Solo se aplican fichas con relaciones locales válidas.
      final remotos = _lista(
        await _solicitud(http, base, 'pull?since=0', 'GET', null),
      );
      await bd.transaction(() async {
        for (final remoto in remotos) {
          final id = remoto['id'];
          if (id is! String) {
            throw const FormatException('UUID remoto inválido.');
          }
          final local = await _obtener(id);
          if (local == null) {
            omitidos++;
            continue;
          }
          final ms = remoto['updatedAtMs'];
          if (ms is! int) throw const FormatException('Fecha remota inválida.');
          if (ms > local.fechaActualizacion.millisecondsSinceEpoch &&
              !await _aplicar(local, remoto)) {
            omitidos++;
          }
        }
      });
      return ResultadoSync(pendientes.length, omitidos);
    } finally {
      http.close(force: true);
    }
  }

  Future<Animal?> _obtener(String id) => (bd.select(
    bd.animales,
  )..where((a) => a.idAnimal.equals(id))).getSingleOrNull();

  Future<bool> _aplicar(Animal local, Map<String, dynamic> r) async {
    final ms = r['updatedAtMs'];
    final eliminado = r['isDeleted'];
    if (ms is! int ||
        ms <= 0 ||
        eliminado is! bool ||
        r['codigoInterno'] is! String ||
        r['sexo'] is! String ||
        r['categoria'] is! String ||
        r['precisionFechaNacimiento'] is! String ||
        (r['nombre'] != null && r['nombre'] is! String) ||
        (r['arete'] != null && r['arete'] is! String)) {
      throw const FormatException('La API devolvió una ficha inválida.');
    }
    // Finca, parto y nacimiento requieren validar y sincronizar el historial completo.
    if (r['idFincaActual'] != local.idFincaActual ||
        r['idPartoOrigen'] != local.idPartoOrigen ||
        r['fechaNacimientoMs'] != local.fechaNacimiento?.millisecondsSinceEpoch) {
      return false;
    }
    final fecha = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    await (bd.update(
      bd.animales,
    )..where((a) => a.idAnimal.equals(local.idAnimal))).write(
      AnimalesCompanion(
        codigoInterno: Value(r['codigoInterno'] as String),
        nombre: Value(r['nombre'] as String?),
        arete: Value(r['arete'] as String?),
        sexo: Value(r['sexo'] as String),
        categoria: Value(r['categoria'] as String),
        precisionFechaNacimiento: Value(
          r['precisionFechaNacimiento'] as String,
        ),
        fechaActualizacion: Value(fecha),
        fechaEliminacion: Value(eliminado ? fecha : null),
        estadoSync: const Value('sincronizado'),
      ),
    );
    return true;
  }

  Map<String, Object?> _jsonAnimal(Animal a) => {
    'id': a.idAnimal,
    'idFincaActual': a.idFincaActual,
    'idPartoOrigen': a.idPartoOrigen,
    'codigoInterno': a.codigoInterno,
    'nombre': a.nombre,
    'arete': a.arete,
    'sexo': a.sexo,
    'categoria': a.categoria,
    'fechaNacimientoMs': a.fechaNacimiento?.millisecondsSinceEpoch,
    'precisionFechaNacimiento': a.precisionFechaNacimiento,
    'updatedAtMs': a.fechaActualizacion.millisecondsSinceEpoch,
    'isDeleted': a.fechaEliminacion != null,
  };

  Future<Object?> _solicitud(
    HttpClient http,
    Uri base,
    String path,
    String metodo,
    Object? body,
  ) async {
    final uri = Uri.parse('${base.toString()}/$path');
    final request = await http
        .openUrl(metodo, uri)
        .timeout(const Duration(seconds: 10));
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close().timeout(const Duration(seconds: 15));
    final texto = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('La API respondió ${response.statusCode}.', uri: uri);
    }
    return jsonDecode(texto);
  }

  List<Map<String, dynamic>> _lista(Object? valor) {
    if (valor is! List) {
      throw const FormatException('Respuesta de API inválida.');
    }
    return valor.map((e) {
      if (e is! Map<String, dynamic>) {
        throw const FormatException('Ficha remota inválida.');
      }
      return e;
    }).toList();
  }
}

class ResultadoSync {
  const ResultadoSync(this.enviados, this.omitidos);
  final int enviados;
  final int omitidos;
}
