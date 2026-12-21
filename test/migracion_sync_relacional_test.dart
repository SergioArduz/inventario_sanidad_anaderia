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

void main() {
  test('migra datos previos y registra inserción, edición y baja', () async {
    final dir = await Directory.systemTemp.createTemp('sync_migracion_');
    final file = File('${dir.path}/base.sqlite');
    final fecha = DateTime.utc(2025, 1, 2, 3, 4, 5, 123, 456);
    var vieja = BaseVersionUno(NativeDatabase(file));
    await vieja.into(vieja.fincas).insert(FincasCompanion.insert(
      idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await vieja.close();
    final bd = BaseDeDatos(NativeDatabase(file));
    addTearDown(() async { await bd.close(); await dir.delete(recursive: true); });
    Future<Map<String, Object?>> meta() async => (await bd.customSelect(
      "SELECT * FROM sync_metadata WHERE entity_type = 'fincas' AND entity_id = 'f'",
    ).getSingle()).data;
    expect((await bd.select(bd.fincas).getSingle()).nombre, 'Finca');
    expect((await meta())['sync_status'], 'PENDING_INSERT');
    expect((await meta())['updated_at_ms'], fecha.millisecondsSinceEpoch);
    expect((await bd.select(bd.fincas).getSingle()).fechaActualizacion, fecha);
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      const FincasCompanion(estadoSync: Value('sincronizado')));
    expect((await meta())['remote_id'], 'f');
    expect((await meta())['sync_status'], 'SYNCED');
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      const FincasCompanion(nombre: Value('Nueva'), estadoSync: Value('pendiente')));
    expect((await meta())['sync_status'], 'PENDING_UPDATE');
    await (bd.update(bd.fincas)..where((f) => f.idFinca.equals('f'))).write(
      FincasCompanion(fechaEliminacion: Value(fecha), estadoSync: const Value('pendiente')));
    expect((await meta())['sync_status'], 'PENDING_DELETE');
    expect((await meta())['is_deleted'], 1);
    expect(await bd.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });
}
