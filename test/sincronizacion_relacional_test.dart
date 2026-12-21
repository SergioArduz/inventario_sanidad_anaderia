import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';

void main() {
  test('dos bases intercambian animal, dependencias y edición', () async {
    final a = BaseDeDatos(NativeDatabase.memory());
    final b = BaseDeDatos(NativeDatabase.memory());
    final dir = await Directory.systemTemp.createTemp('sync_fotos_');
    addTearDown(() => dir.delete(recursive: true));
    addTearDown(a.close);
    addTearDown(b.close);
    final fecha = DateTime.utc(2025);
    const finca = '10000000-0000-4000-8000-000000000001';
    const usuario = '20000000-0000-4000-8000-000000000001';
    await a.into(a.fincas).insert(FincasCompanion.insert(idFinca: finca, nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await a.into(a.usuarios).insert(UsuariosCompanion.insert(idUsuario: usuario, nombre: 'Ana', apellido: 'Perez', estado: 'activo', rolGeneral: 'productor', fechaActualizacion: fecha));
    final repoA = RepositorioAnimalesDrift(a, ahora: () => fecha);
    final animal = await repoA.registrarExistente(idFinca: finca, idUsuarioResponsable: usuario, codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida');
    final actividad = fecha.add(const Duration(days: 1));
    await a.into(a.jornadasSanitarias).insert(JornadasSanitariasCompanion.insert(idJornada: '30000000-0000-4000-8000-000000000001', idFinca: finca, idUsuarioResponsable: usuario, tipoAtencion: 'vacuna', fechaJornada: actividad, fechaActualizacion: actividad));
    await a.into(a.atencionesAnimal).insert(AtencionesAnimalCompanion.insert(idAtencion: '40000000-0000-4000-8000-000000000001', idJornada: '30000000-0000-4000-8000-000000000001', idAnimal: animal.idAnimal, estadoAtencion: 'pendiente', fechaActualizacion: actividad));
    await a.into(a.ordenos).insert(OrdenosCompanion.insert(idOrdeno: '50000000-0000-4000-8000-000000000001', idVaca: animal.idAnimal, idFinca: finca, idUsuarioResponsable: usuario, fecha: actividad, turno: 'mañana', litros: 8.5, fechaActualizacion: actividad));
    final archivo = File('${dir.path}/origen.jpg');
    await archivo.writeAsBytes([1, 2, 3, 4]);
    await a.into(a.evidenciasFotograficas).insert(EvidenciasFotograficasCompanion.insert(idEvidencia: '60000000-0000-4000-8000-000000000001', idAnimal: Value(animal.idAnimal), fechaCaptura: actividad, rutaLocal: Value(archivo.path), fechaActualizacion: actividad));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final datos = <String, Map<Object?, Map<String, dynamic>>>{
      for (final k in SincronizadorRelacional.esquema.keys) k: {},
    };
    server.listen((req) async {
      final lote = jsonDecode(await utf8.decoder.bind(req).join()) as Map<String, dynamic>;
      for (final tabla in datos.keys) {
        for (final dynamic item in lote[tabla] as List) {
          final fila = Map<String, dynamic>.from(item as Map);
          final previa = datos[tabla]![fila['id']];
          if (previa == null || (fila['updated_at_ms'] as int) > (previa['updated_at_ms'] as int)) {
            datos[tabla]![fila['id']] = fila;
          }
        }
      }
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({for (final e in datos.entries) e.key: e.value.values.toList()}));
      await req.response.close();
    });
    final url = Platform.environment['SYNC_TEST_URL'] ?? 'http://127.0.0.1:${server.port}/api/sync/relacional';
    final token = Platform.environment['SYNC_TEST_TOKEN'] ?? '';
    await SincronizadorRelacional(a, url, token: token, directorioFotos: dir).sincronizar();
    expect((await repoA.obtener(animal.idAnimal))!.estadoSync, 'sincronizado');
    await SincronizadorRelacional(b, url, token: token, directorioFotos: dir).sincronizar();
    expect(await b.select(b.jornadasSanitarias).get(), hasLength(1));
    expect(await b.select(b.atencionesAnimal).get(), hasLength(1));
    expect((await b.select(b.ordenos).get()).single.litros, 8.5);
    final evidencia = (await b.select(b.evidenciasFotograficas).get()).single;
    expect(evidencia.rutaLocal, isNot(archivo.path));
    expect(await File(evidencia.rutaLocal!).readAsBytes(), [1, 2, 3, 4]);
    final repoB = RepositorioAnimalesDrift(b, ahora: () => fecha.add(const Duration(days: 1)));
    final copia = (await repoB.obtener(animal.idAnimal))!;
    expect(copia.codigoInterno, 'A1');
    copia.nombre = 'Luna';
    await repoB.actualizar(copia);
    await SincronizadorRelacional(b, url, token: token, directorioFotos: dir).sincronizar();
    await SincronizadorRelacional(b, url, token: token, directorioFotos: dir).sincronizar();
    final edicionAnterior = (await repoA.obtener(animal.idAnimal))!;
    edicionAnterior.nombre = 'Cambio anterior';
    await repoA.actualizar(edicionAnterior);
    await SincronizadorRelacional(a, url, token: token, directorioFotos: dir).sincronizar();
    expect((await repoA.obtener(animal.idAnimal))!.nombre, 'Luna');
    expect(await a.select(a.animales).get(), hasLength(1));
    expect(await a.select(a.movimientosInventario).get(), hasLength(1));
    final eliminada = actividad.add(const Duration(days: 2));
    await (a.update(a.evidenciasFotograficas)..where((e) => e.idEvidencia.equals(evidencia.idEvidencia))).write(
      EvidenciasFotograficasCompanion(fechaEliminacion: Value(eliminada), fechaActualizacion: Value(eliminada), estadoSync: const Value('pendiente')));
    await SincronizadorRelacional(a, url, token: token, directorioFotos: dir).sincronizar();
    await SincronizadorRelacional(b, url, token: token, directorioFotos: dir).sincronizar();
    expect((await b.select(b.evidenciasFotograficas).get()).single.fechaEliminacion, isNotNull);
  });
}
