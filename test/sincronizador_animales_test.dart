import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_animales.dart';

void main() {
  test('PUSH confirma y PULL aplica ganador y borrado sin perder historial', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    final fecha = DateTime.utc(2026);
    await bd.into(bd.fincas).insert(FincasCompanion.insert(
        idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await bd.into(bd.usuarios).insert(UsuariosCompanion.insert(
        idUsuario: 'u', nombre: 'Ana', apellido: 'Pérez', estado: 'activo',
        rolGeneral: 'productor', fechaActualizacion: fecha));
    final repo = RepositorioAnimalesDrift(bd, ahora: () => fecha);
    final animal = await repo.registrarExistente(idFinca: 'f', idUsuarioResponsable: 'u',
        codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida');
    final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => servidor.close(force: true));
    Map<String, dynamic>? remoto;
    servidor.listen((req) async {
      req.response.headers.contentType = ContentType.json;
      if (req.method == 'POST') {
        final datos = jsonDecode(await utf8.decoder.bind(req).join()) as List;
        remoto ??= Map<String, dynamic>.from(datos.single as Map);
        req.response.write(jsonEncode([remoto]));
      } else {
        req.response.write(jsonEncode([?remoto]));
      }
      await req.response.close();
    });
    final sync = SincronizadorAnimales(bd, 'http://127.0.0.1:${servidor.port}/api/sync/animales');
    await sync.sincronizar();
    expect((await repo.obtener(animal.idAnimal))!.estadoSync, 'sincronizado');
    remoto!['nombre'] = 'Ganadora remota';
    remoto!['updatedAtMs'] = fecha.millisecondsSinceEpoch + 1000;
    await sync.sincronizar();
    expect((await repo.obtener(animal.idAnimal))!.nombre, 'Ganadora remota');
    remoto!['isDeleted'] = true;
    remoto!['updatedAtMs'] = fecha.millisecondsSinceEpoch + 2000;
    await sync.sincronizar();
    expect(await repo.obtener(animal.idAnimal), isNull);
    expect(await bd.select(bd.movimientosInventario).get(), hasLength(1));
  });

  test('fallo de red conserva registros pendientes', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    final fecha = DateTime.utc(2026);
    await bd.into(bd.fincas).insert(FincasCompanion.insert(
      idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await bd.into(bd.usuarios).insert(UsuariosCompanion.insert(
      idUsuario: 'u', nombre: 'Ana', apellido: 'Pérez', estado: 'activo',
      rolGeneral: 'productor', fechaActualizacion: fecha));
    final repo = RepositorioAnimalesDrift(bd, ahora: () => fecha);
    final animal = await repo.registrarExistente(idFinca: 'f', idUsuarioResponsable: 'u',
      codigoInterno: 'A2', sexo: 'hembra', categoria: 'vaca',
      precisionFechaNacimiento: 'desconocida');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    await expectLater(SincronizadorAnimales(bd, 'http://127.0.0.1:$port').sincronizar(), throwsA(isA<Exception>()));
    expect((await repo.obtener(animal.idAnimal))!.estadoSync, 'pendiente');
  });
}
