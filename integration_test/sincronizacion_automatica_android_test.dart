import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:integration_test/integration_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizacion_automatica.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';

const usarRedReal = bool.fromEnvironment('RED_REAL');

const finca = '10000000-0000-4000-8000-000000000001';
const usuario = '20000000-0000-4000-8000-000000000001';

Future<void> esperar(Future<bool> Function() condicion) async {
  final limite = DateTime.now().add(const Duration(seconds: 60));
  while (!await condicion()) {
    if (DateTime.now().isAfter(limite)) {
      throw StateError('Tiempo de espera agotado');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android sincroniza al iniciar y recuperar conexión', (
    tester,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final bd = BaseDeDatos(NativeDatabase.memory());
    final cambios = StreamController<List<ConnectivityResult>>.broadcast();
    var conectado = true;
    var esperarRedReal = false;
    var sePerdioRed = false;
    final eventos = Connectivity().onConnectivityChanged.listen((resultado) {
      if (!esperarRedReal) return;
      if (resultado.contains(ConnectivityResult.none)) {
        sePerdioRed = true;
        debugPrint("RED_DESCONECTADA");
      } else if (sePerdioRed) {
        conectado = true;
        cambios.add(resultado);
      }
    });
    final fecha = DateTime.utc(2025);
    final central = <String, Map<String, Map<String, dynamic>>>{
      for (final tabla in SincronizadorRelacional.esquema.keys) tabla: {},
    };

    var solicitudes = 0;
    server.listen((req) async {
      solicitudes++;
      if (!conectado) {
        req.response.statusCode = 503;
      } else if (req.uri.path.endsWith('/contexto')) {
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'usuario': usuario,
            'finca': finca,
            'puedeEscribir': true,
          }),
        );
      } else {
        if (req.method == 'POST') {
          final lote = jsonDecode(
            await utf8.decoder.bind(req).join(),
          ) as Map<String, dynamic>;
          for (final tabla in central.keys) {
            for (final valor in (lote[tabla] as List? ?? [])) {
              final fila = Map<String, dynamic>.from(valor as Map);
              if (tabla == 'animales') {
                fila.remove('version_base');
                fila['version'] = 1;
              }
              central[tabla]![fila['id'] as String] = fila;
            }
          }
        }
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            for (final entrada in central.entries)
              entrada.key: entrada.value.values.toList(),
          }),
        );
      }
      await req.response.close();
    });
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: finca,
            nombre: 'Norte',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: usuario,
            nombre: 'Ana',
            apellido: 'Pérez',
            estado: 'activo',
            rolGeneral: 'productor',
            fechaActualizacion: fecha,
          ),
        );
    final repo = RepositorioAnimalesDrift(bd);
    final primero = await repo.registrarExistente(
      idFinca: finca,
      idUsuarioResponsable: usuario,
      codigoInterno: 'INICIO',
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'desconocida',
    );
    const almacenamiento = FlutterSecureStorage();
    final configuracionAnterior = await almacenamiento.read(
      key: 'sincronizacion',
    );
    addTearDown(() async {
      if (configuracionAnterior == null) {
        await almacenamiento.delete(key: 'sincronizacion');
      } else {
        await almacenamiento.write(
          key: 'sincronizacion',
          value: configuracionAnterior,
        );
      }
    });
    final valores = {
      'sincronizacion': jsonEncode({
        'url': 'http://127.0.0.1:${server.port}/api/sync/relacional',
        'token': 'clave',
        'finca': finca,
      }),
    };
    await almacenamiento.write(
      key: 'sincronizacion',
      value: valores['sincronizacion'],
    );
    final servicio = SincronizacionAutomatica(bd, conexion: cambios.stream);
    addTearDown(() async {
      servicio.dispose();
      await eventos.cancel();
      await cambios.close();
      await bd.close();
      await server.close(force: true);
    });
    servicio.iniciar();
    await esperar(
      () async =>
          (await repo.obtener(primero.idAnimal))?.estadoSync == 'sincronizado',
    );
    expect(central['animales'], hasLength(1));
    conectado = false;
    final segundo = await repo.registrarExistente(
      idFinca: finca,
      idUsuarioResponsable: usuario,
      codigoInterno: 'OFFLINE',
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'desconocida',
    );
    await servicio.intentar();
    expect((await repo.obtener(segundo.idAnimal))?.estadoSync, 'pendiente');
    final antes = solicitudes;
    if (usarRedReal) {
      esperarRedReal = true;
      debugPrint('ESPERANDO_CAMBIO_DE_RED');
    } else {
      conectado = true;
      cambios.add([ConnectivityResult.wifi]);
    }
    await esperar(
      () async =>
          (await repo.obtener(segundo.idAnimal))?.estadoSync == 'sincronizado',
    );
    expect(solicitudes, greaterThan(antes));
    expect(central['animales'], hasLength(2));
  });
}
