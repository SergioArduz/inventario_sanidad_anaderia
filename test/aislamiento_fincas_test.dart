import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/registro_sanitario.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/ambito_local_sync.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';
import 'package:uuid/uuid.dart';

const fincas = [
  '10000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000002',
];
const usuarios = [
  '20000000-0000-4000-8000-000000000001',
  '20000000-0000-4000-8000-000000000002',
];

void main() {
  test(
    'v7 conserva datos pendientes y no vincula una base con varias fincas',
    () async {
      final dir = await Directory.systemTemp.createTemp('fincas-v7-');
      final archivo = File('${dir.path}/datos.sqlite');
      final previa = BaseDeDatos(NativeDatabase(archivo));
      final fecha = DateTime.utc(2025);
      for (final finca in fincas) {
        await previa
            .into(previa.fincas)
            .insert(
              FincasCompanion.insert(
                idFinca: finca,
                nombre: finca,
                municipio: 'Tarija',
                fechaActualizacion: fecha,
              ),
            );
      }
      await previa
          .into(previa.usuarios)
          .insert(
            UsuariosCompanion.insert(
              idUsuario: usuarios.first,
              nombre: 'Ana',
              apellido: 'Prueba',
              estado: 'activo',
              rolGeneral: 'productor',
              fechaActualizacion: fecha,
            ),
          );
      final animal = await RepositorioAnimalesDrift(previa).registrarExistente(
        idFinca: fincas.first,
        idUsuarioResponsable: usuarios.first,
        codigoInterno: 'PENDIENTE',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      await previa.customStatement('DROP TABLE ambito_sincronizacion');
      await previa.customStatement('DROP TABLE recordatorios_locales');
      await previa.customStatement('PRAGMA user_version = 7');
      await previa.close();

      final migrada = BaseDeDatos(NativeDatabase(archivo));
      addTearDown(() async {
        await migrada.close();
        await dir.delete(recursive: true);
      });
      await expectLater(
        vincularAmbitoLocal(
          migrada,
          servidor: 'https://prueba.invalid',
          usuario: usuarios.first,
          finca: fincas.first,
        ),
        throwsFormatException,
      );
      expect(
        await migrada.customSelect('SELECT * FROM ambito_sincronizacion').get(),
        isEmpty,
      );
      expect(
        (await RepositorioAnimalesDrift(migrada).obtener(animal.idAnimal))!
            .estadoSync,
        'pendiente',
      );
      expect(
        await migrada.select(migrada.movimientosInventario).get(),
        hasLength(1),
      );
      expect(await migrada.select(migrada.fincas).get(), hasLength(2));
      final meta = await migrada
          .customSelect(
            "SELECT sync_status FROM sync_metadata WHERE entity_type = 'animales'",
          )
          .getSingle();
      expect(meta.read<String>('sync_status'), 'PENDING_INSERT');
    },
  );

  final url = Platform.environment['FINCAS_TEST_URL'];
  test('dos usuarios aíslan datos, adjuntos, conflictos y escrituras en PostgreSQL', () async {
    final tokens = List.generate(
      2,
      (i) => Platform.environment['FINCAS_TEST_TOKEN_$i']!,
    );
    final bases = List.generate(2, (_) => BaseDeDatos(NativeDatabase.memory()));
    final directorio = await Directory.systemTemp.createTemp('fincas-fotos-');
    for (final base in bases) {
      addTearDown(base.close);
    }
    addTearDown(() => directorio.delete(recursive: true));
    final cliente = HttpClient();
    addTearDown(() => cliente.close(force: true));

    Future<(int, String)> api(
      int usuario,
      String finca,
      String ruta, [
      Object? lote,
    ]) async {
      final req = await cliente.openUrl(
        lote == null ? 'GET' : 'POST',
        Uri.parse('$url/$ruta'),
      );
      if (usuario >= 0) {
        req.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${tokens[usuario]}',
        );
      }
      req.headers.set('X-Finca-Id', finca);
      if (lote != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(lote));
      }
      final respuesta = await req.close();
      return (
        respuesta.statusCode,
        await respuesta.transform(utf8.decoder).join(),
      );
    }

    expect((await api(-1, fincas.first, 'pull')).$1, 401);
    expect((await api(0, fincas.last, 'pull')).$1, 403);
    expect((await api(1, fincas.first, 'contexto')).$1, 403);
    final repos = bases.map(RepositorioAnimalesDrift.new).toList();
    final sincronizadores = List.generate(
      2,
      (i) => SincronizadorRelacional(
        bases[i],
        url!,
        token: tokens[i],
        finca: fincas[i],
        directorioFotos: directorio,
      ),
    );
    const uuid = Uuid();
    final ids = <String>[];
    final fotos = <String>[];
    for (var i = 0; i < 2; i++) {
      final bd = bases[i];
      await sincronizadores[i].sincronizar();
      expect((await bd.select(bd.fincas).getSingle()).idFinca, fincas[i]);
      expect((await bd.select(bd.usuarios).getSingle()).idUsuario, usuarios[i]);
      final ficha = await repos[i].registrarExistente(
        idFinca: fincas[i],
        idUsuarioResponsable: usuarios[i],
        codigoInterno: 'CODIGO-COMPARTIDO',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      ids.add(ficha.idAnimal);
      final foto = await File('${directorio.path}/foto-$i')
          .writeAsBytes([1, i, 3]);
      fotos.add(uuid.v4());
      await bd
          .into(bd.evidenciasFotograficas)
          .insert(
            EvidenciasFotograficasCompanion.insert(
              idEvidencia: fotos[i],
              idAnimal: Value(ids[i]),
              fechaCaptura: DateTime.now().toUtc(),
              fechaActualizacion: DateTime.now().toUtc(),
              rutaLocal: Value(foto.path),
            ),
          );
      await sincronizadores[i].sincronizar();
      expect((await repos[i].obtener(ids[i]))!.estadoSync, 'sincronizado');
      expect(
        (await bd.select(bd.evidenciasFotograficas).getSingle()).estadoSync,
        'sincronizado',
      );
    }

    Future<Map<String, dynamic>> instantanea(int i, [Object? lote]) async {
      final (estado, cuerpo) = await api(
        i,
        fincas[i],
        lote == null ? 'pull' : 'push',
        lote,
      );
      expect(estado, 200);
      for (final id in [
        fincas[1 - i],
        usuarios[1 - i],
        ids[1 - i],
        fotos[1 - i],
      ]) {
        expect(cuerpo, isNot(contains(id)));
      }
      final resultado = jsonDecode(cuerpo) as Map<String, dynamic>;
      expect(
        (resultado['animales'] as List).where((a) => a['id'] == ids[i]),
        hasLength(1),
      );
      expect(
        (resultado['evidencias_fotograficas'] as List).single['id'],
        fotos[i],
      );
      return resultado;
    }

    final propia = await instantanea(0, {});
    await RegistroSanitario(bases.first).registrar(
      idAnimal: ids.first,
      idFinca: fincas.first,
      idResponsable: usuarios.first,
      tipo: 'vacuna',
      fecha: DateTime.now().toUtc(),
      proxima: DateTime.now().toUtc().add(const Duration(days: 30)),
      producto: 'Vacuna de prueba',
    );
    await sincronizadores.first.sincronizar();
    final segundoDispositivo = BaseDeDatos(NativeDatabase.memory());
    addTearDown(segundoDispositivo.close);
    await SincronizadorRelacional(
      segundoDispositivo,
      url!,
      token: tokens.first,
      finca: fincas.first,
      directorioFotos: directorio,
    ).sincronizar();
    expect(
      await RepositorioAtencionesDrift(segundoDispositivo)
          .listarRealizadas(idAnimal: ids.first),
      hasLength(1),
    );
    expect(
      await RepositorioAtencionesDrift(segundoDispositivo)
          .listarPendientes(idAnimal: ids.first),
      hasLength(1),
    );
    final respuestaAjena = await api(1, fincas.last, 'pull');
    expect(respuestaAjena.$2, isNot(contains('Vacuna de prueba')));
    final ajena = await instantanea(1);
    final fichaA = Map<String, dynamic>.from(
      (propia['animales'] as List).singleWhere((a) => a['id'] == ids.first),
    );
    fichaA['version_base'] = fichaA.remove('version');
    fichaA['nombre'] = 'Cambio permitido';
    final fotoEnOtraFinca =
        Map<String, dynamic>.from(
            (propia['evidencias_fotograficas'] as List).single,
          )
          ..['id'] = uuid.v4()
          ..['id_animal'] = ids.last;
    expect(
      (await api(0, fincas[0], 'push', {
        'animales': [fichaA],
        'evidencias_fotograficas': [fotoEnOtraFinca],
      })).$1,
      403,
    );
    expect(
      ((await instantanea(0))['animales'] as List).singleWhere(
        (a) => a['id'] == ids.first,
      )['nombre'],
      isNull,
    );

    final fichaB = Map<String, dynamic>.from(
      (ajena['animales'] as List).single,
    );
    fichaB['version_base'] = fichaB.remove('version');
    fichaB['id_finca_actual'] = fincas.first;
    expect(
      (await api(0, fincas[0], 'push', {
        'animales': [fichaB],
      })).$1,
      403,
    );
    expect(
      (await api(0, fincas[0], 'push', {
        'asignaciones_finca': propia['asignaciones_finca'],
      })).$1,
      403,
    );
    await instantanea(0, {
      'animales': [fichaA],
    });
    fichaA['nombre'] = 'Otra edición';
    final conflicto = await api(0, fincas[0], 'push', {
      'animales': [fichaA],
    });
    expect(conflicto.$1, 409);
    expect((jsonDecode(conflicto.$2) as Map)['id'], ids.first);
    expect(conflicto.$2, isNot(contains(ids.last)));
    await instantanea(1);

    final cruzada = SincronizadorRelacional(
      bases.first,
      url,
      token: tokens.last,
      finca: fincas.last,
    );
    await expectLater(cruzada.sincronizar(), throwsFormatException);
    expect(await repos.first.obtener(ids.last), isNull);
  }, skip: url == null);
}
