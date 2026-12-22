import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';

class BaseVersionUno extends BaseDeDatos {
  BaseVersionUno(super.executor);
  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(m.createAll),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

class BaseVersionCuatro extends BaseDeDatos {
  BaseVersionCuatro(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('''CREATE TABLE sync_metadata (
        entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, remote_id TEXT,
        sync_status TEXT NOT NULL, updated_at_ms INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL, PRIMARY KEY(entity_type, entity_id))''');
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

class BaseVersionCinco extends BaseVersionCuatro {
  BaseVersionCinco(super.executor);
  @override
  int get schemaVersion => 5;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await super.migration.onCreate(m);
      await customStatement(
        'CREATE TABLE conflictos_animales (id_animal TEXT PRIMARY KEY REFERENCES animales(id_animal), version_remota INTEGER NOT NULL, copia_remota TEXT NOT NULL, creada_en INTEGER NOT NULL)',
      );
      await customStatement(
        'CREATE TABLE historial_conflictos_animales (id INTEGER PRIMARY KEY AUTOINCREMENT, id_animal TEXT NOT NULL, copia_local TEXT NOT NULL, copia_remota TEXT NOT NULL, eleccion TEXT NOT NULL, resuelta_en INTEGER NOT NULL)',
      );
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

class BaseVersionSeis extends BaseVersionCinco {
  BaseVersionSeis(super.executor);
  @override
  int get schemaVersion => 6;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await super.migration.onCreate(m);
      await customStatement(
        'CREATE TABLE historial_remoto_conflicto (id_animal TEXT PRIMARY KEY REFERENCES conflictos_animales(id_animal) ON DELETE CASCADE, movimientos TEXT NOT NULL, fincas TEXT NOT NULL, usuarios TEXT NOT NULL)',
      );
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

void main() {
  test('migra v6 conservando el historial remoto pendiente', () async {
    final dir = await Directory.systemTemp.createTemp('sync_v6_');
    final archivo = File('${dir.path}/base.sqlite');
    final vieja = BaseVersionSeis(NativeDatabase(archivo));
    final fecha = DateTime.utc(2025);
    await vieja
        .into(vieja.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await vieja
        .into(vieja.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: 'a',
            idFincaActual: 'f',
            codigoInterno: 'A1',
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            fechaActualizacion: fecha,
          ),
        );
    await vieja.customStatement(
      'INSERT INTO conflictos_animales VALUES (?, ?, ?, ?)',
      ['a', 2, '{}', 1],
    );
    await vieja.customStatement(
      'INSERT INTO historial_remoto_conflicto VALUES (?, ?, ?, ?)',
      ['a', '[{"tipo":"traslado"}]', '[]', '[]'],
    );
    await vieja.close();
    final actual = BaseDeDatos(NativeDatabase(archivo));
    addTearDown(() async {
      await actual.close();
      await dir.delete(recursive: true);
    });
    expect(
      (await actual
              .customSelect(
                'SELECT movimientos FROM historial_remoto_conflicto',
              )
              .getSingle())
          .read<String>('movimientos'),
      '[{"tipo":"traslado"}]',
    );
    expect(
      await actual
          .customSelect('SELECT * FROM archivo_movimientos_conflicto')
          .get(),
      isEmpty,
    );
  });
  test('migra conflictos v5 sin perder la edición local', () async {
    final dir = await Directory.systemTemp.createTemp('sync_v5_');
    final archivo = File('${dir.path}/base.sqlite');
    final vieja = BaseVersionCinco(NativeDatabase(archivo));
    final fecha = DateTime.utc(2025);
    await vieja
        .into(vieja.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await vieja
        .into(vieja.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: 'a',
            idFincaActual: 'f',
            codigoInterno: 'A1',
            nombre: const Value('Local'),
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            estadoSync: const Value('enConflicto'),
            fechaActualizacion: fecha,
          ),
        );
    await vieja.customStatement(
      'INSERT INTO conflictos_animales VALUES (?, ?, ?, ?)',
      ['a', 2, '{"nombre":"Remoto"}', 1],
    );
    await vieja.close();
    final actual = BaseDeDatos(NativeDatabase(archivo));
    addTearDown(() async {
      await actual.close();
      await dir.delete(recursive: true);
    });
    expect((await actual.select(actual.animales).getSingle()).nombre, 'Local');
    expect(
      (await actual
              .customSelect('SELECT copia_remota FROM conflictos_animales')
              .getSingle())
          .read<String>('copia_remota'),
      '{"nombre":"Remoto"}',
    );
    expect(
      await actual
          .customSelect('SELECT * FROM historial_remoto_conflicto')
          .get(),
      isEmpty,
    );
  });
  test('la migración desde v4 conserva cambios pendientes', () async {
    final dir = await Directory.systemTemp.createTemp('sync_v4_');
    final file = File('${dir.path}/base.sqlite');
    final antigua = BaseVersionCuatro(NativeDatabase(file));
    final fecha = DateTime.utc(2025);
    await antigua
        .into(antigua.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Pendiente',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await antigua
        .into(antigua.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: 'a',
            idFincaActual: 'f',
            codigoInterno: 'A1',
            nombre: const Value('Edición sin conexión'),
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            fechaActualizacion: fecha,
          ),
        );
    await antigua.customStatement(
      "INSERT INTO sync_metadata VALUES ('fincas', 'f', NULL, 'PENDING_INSERT', 1735689600000, 0)",
    );
    await antigua.customStatement(
      "INSERT INTO sync_metadata VALUES ('animales', 'a', 'a', 'PENDING_UPDATE', 1735689600000, 0)",
    );
    await antigua.close();
    final actual = BaseDeDatos(NativeDatabase(file));
    addTearDown(() async {
      await actual.close();
      await dir.delete(recursive: true);
    });
    expect(
      (await actual.select(actual.fincas).getSingle()).nombre,
      'Pendiente',
    );
    expect(
      (await actual.select(actual.animales).getSingle()).nombre,
      'Edición sin conexión',
    );
    final meta = await actual
        .customSelect(
          "SELECT sync_status FROM sync_metadata WHERE entity_type = 'fincas'",
        )
        .getSingle();
    expect(meta.read<String>('sync_status'), 'PENDING_INSERT');
    final animalMeta = await actual
        .customSelect(
          "SELECT sync_status FROM sync_metadata WHERE entity_type = 'animales'",
        )
        .getSingle();
    expect(animalMeta.read<String>('sync_status'), 'PENDING_UPDATE');
    expect(
      await actual.customSelect('SELECT * FROM conflictos_animales').get(),
      isEmpty,
    );
    expect(
      await actual
          .customSelect('SELECT * FROM historial_remoto_conflicto')
          .get(),
      isEmpty,
    );
  });
  test('migra datos previos y registra inserción, edición y baja', () async {
    final dir = await Directory.systemTemp.createTemp('sync_migracion_');
    final file = File('${dir.path}/base.sqlite');
    final fecha = DateTime.utc(2025, 1, 2, 3, 4, 5, 123, 456);
    var vieja = BaseVersionUno(NativeDatabase(file));
    await vieja
        .into(vieja.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await vieja.close();
    final bd = BaseDeDatos(NativeDatabase(file));
    addTearDown(() async {
      await bd.close();
      await dir.delete(recursive: true);
    });
    Future<Map<String, Object?>> meta() async =>
        (await bd
                .customSelect(
                  "SELECT * FROM sync_metadata WHERE entity_type = 'fincas' AND entity_id = 'f'",
                )
                .getSingle())
            .data;
    expect((await bd.select(bd.fincas).getSingle()).nombre, 'Finca');
    expect((await meta())['sync_status'], 'PENDING_INSERT');
    expect((await meta())['updated_at_ms'], fecha.millisecondsSinceEpoch);
    expect((await bd.select(bd.fincas).getSingle()).fechaActualizacion, fecha);
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      const FincasCompanion(estadoSync: Value('sincronizado')),
    );
    expect((await meta())['remote_id'], 'f');
    expect((await meta())['sync_status'], 'SYNCED');
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      const FincasCompanion(
        nombre: Value('Nueva'),
        estadoSync: Value('pendiente'),
      ),
    );
    expect((await meta())['sync_status'], 'PENDING_UPDATE');
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      FincasCompanion(
        fechaEliminacion: Value(fecha),
        estadoSync: const Value('pendiente'),
      ),
    );
    expect((await meta())['sync_status'], 'PENDING_DELETE');
    expect((await meta())['is_deleted'], 1);
    expect(await bd.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });
}
