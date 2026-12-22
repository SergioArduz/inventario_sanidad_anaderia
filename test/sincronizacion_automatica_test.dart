import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizacion_automatica.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';

const finca = '10000000-0000-4000-8000-000000000001';
const usuario = '20000000-0000-4000-8000-000000000001';

Future<void> esperar(Future<bool> Function() condicion) async {
  final limite = DateTime.now().add(const Duration(seconds: 8));
  while (!await condicion()) {
    if (DateTime.now().isAfter(limite)) {
      throw StateError('Tiempo de espera agotado');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  test(
    'al iniciar y recuperar conexión envía cambios guardados sin conexión',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final bd = BaseDeDatos(NativeDatabase.memory());
      final cambios = StreamController<List<ConnectivityResult>>.broadcast();
      final fecha = DateTime.utc(2025);
      final central = <String, Map<String, Map<String, dynamic>>>{
        for (final tabla in SincronizadorRelacional.esquema.keys) tabla: {},
      };
      var conectado = true;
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
      FlutterSecureStorage.setMockInitialValues({
        'sincronizacion': jsonEncode({
          'url': 'http://127.0.0.1:${server.port}/api/sync/relacional',
          'token': 'clave',
          'finca': finca,
        }),
      });
      final servicio = SincronizacionAutomatica(
        bd,
        conexion: cambios.stream,
        intervaloConsulta: const Duration(milliseconds: 250),
      );
      addTearDown(() async {
        servicio.dispose();
        await cambios.close();
        await bd.close();
        await server.close(force: true);
      });
      servicio.iniciar();
      await esperar(
        () async =>
            (await repo.obtener(primero.idAnimal))?.estadoSync ==
            'sincronizado',
      );
      expect(central['animales'], hasLength(1));
      conectado = false;
      final solicitudesAntesDeGuardar = solicitudes;
      final segundo = await repo.registrarExistente(
        idFinca: finca,
        idUsuarioResponsable: usuario,
        codigoInterno: 'OFFLINE',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      await esperar(() async => solicitudes > solicitudesAntesDeGuardar);
      expect((await repo.obtener(segundo.idAnimal))?.estadoSync, 'pendiente');
      final antes = solicitudes;
      conectado = true;
      cambios.add([ConnectivityResult.wifi]);
      await esperar(
        () async =>
            (await repo.obtener(segundo.idAnimal))?.estadoSync ==
            'sincronizado',
      );
      expect(solicitudes, greaterThan(antes));
      expect(central['animales'], hasLength(2));
      final tercero = await repo.registrarExistente(
        idFinca: finca,
        idUsuarioResponsable: usuario,
        codigoInterno: 'EN-LINEA',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      await esperar(
        () async =>
            (await repo.obtener(tercero.idAnimal))?.estadoSync ==
            'sincronizado',
      );
      expect(central['animales'], hasLength(3));
      final remoto = central['animales']![tercero.idAnimal]!;
      remoto['nombre'] = 'Cambio desde la computadora';
      remoto['version'] = (remoto['version'] as int) + 1;
      remoto['updated_at_ms'] = (remoto['updated_at_ms'] as int) + 1;
      await esperar(
        () async =>
            (await repo.obtener(tercero.idAnimal))?.nombre ==
            'Cambio desde la computadora',
      );
    },
  );
}
