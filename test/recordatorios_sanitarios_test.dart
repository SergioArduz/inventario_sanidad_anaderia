import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/registro_sanitario.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/recordatorios/recordatorios_sanitarios.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('migra desde v8 sin perder datos', () async {
    final carpeta = await Directory.systemTemp.createTemp(
      'migracion_recordatorios',
    );
    final archivo = File('${carpeta.path}/local.sqlite');
    var bd = BaseDeDatos(NativeDatabase(archivo));
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: DateTime.now(),
          ),
        );
    await bd.customStatement('DROP TABLE recordatorios_locales');
    await bd.customStatement('PRAGMA user_version = 8');
    await bd.close();
    bd = BaseDeDatos(NativeDatabase(archivo));
    expect((await bd.select(bd.fincas).get()).single.idFinca, 'f');
    expect(
      await bd.customSelect('SELECT * FROM recordatorios_locales').get(),
      isEmpty,
    );
    await bd.close();
    await carpeta.delete(recursive: true);
  });
  test(
    'reconstruye la alarma desde SQLite al reabrir y cancela al completar',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const zona = MethodChannel('flutter_timezone');
      const notificaciones = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final llamadas = <MethodCall>[];
      messenger.setMockMethodCallHandler(
        zona,
        (call) async => 'America/La_Paz',
      );
      messenger.setMockMethodCallHandler(notificaciones, (call) async {
        llamadas.add(call);
        if (call.method == 'initialize' ||
            call.method == 'requestNotificationsPermission' ||
            call.method == 'areNotificationsEnabled') {
          return true;
        }
        return null;
      });
      final carpeta = await Directory.systemTemp.createTemp(
        'recordatorios_test',
      );
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(zona, null);
        messenger.setMockMethodCallHandler(notificaciones, null);
        await carpeta.delete(recursive: true);
      });
      final archivo = File('${carpeta.path}/local.sqlite');
      var bd = BaseDeDatos(NativeDatabase(archivo));
      final fecha = DateTime.now().subtract(const Duration(days: 1));
      await bd
          .into(bd.fincas)
          .insert(
            FincasCompanion.insert(
              idFinca: 'f',
              nombre: 'Finca',
              municipio: 'Tarija',
              fechaActualizacion: fecha,
            ),
          );
      await bd
          .into(bd.usuarios)
          .insert(
            UsuariosCompanion.insert(
              idUsuario: 'u',
              nombre: 'Ana',
              apellido: 'Pérez',
              estado: 'activo',
              rolGeneral: 'productor',
              fechaActualizacion: fecha,
            ),
          );
      final animal = await RepositorioAnimalesDrift(bd, ahora: () => fecha)
          .registrarExistente(
            idFinca: 'f',
            idUsuarioResponsable: 'u',
            codigoInterno: 'A1',
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
          );
      await RegistroSanitario(bd).registrar(
        idAnimal: animal.idAnimal,
        idFinca: 'f',
        idResponsable: 'u',
        tipo: 'vacuna',
        fecha: fecha,
        proxima: DateTime.now().add(const Duration(days: 3)),
      );
      var servicio = RecordatoriosSanitarios(bd);
      await servicio.inicializar();
      final primera =
          llamadas.lastWhere((c) => c.method == 'zonedSchedule').arguments
              as Map;
      final id = primera['id'];
      await servicio.dispose();
      await bd.close();
      llamadas.clear();
      bd = BaseDeDatos(NativeDatabase(archivo));
      servicio = RecordatoriosSanitarios(bd);
      await servicio.inicializar();
      final segunda =
          llamadas.lastWhere((c) => c.method == 'zonedSchedule').arguments
              as Map;
      expect(segunda['id'], id);
      expect(segunda['payload'], primera['payload']);
      await (bd.update(
        bd.atencionesAnimal,
      )..where((a) => a.idAtencion.equals(primera['payload'] as String))).write(
        const AtencionesAnimalCompanion(
          estadoAtencion: drift.Value('realizada'),
        ),
      );
      await servicio.reconciliar();
      expect(
        llamadas
            .where((c) => c.method == 'cancel')
            .any((c) => (c.arguments as Map)['id'] == id),
        isTrue,
      );
      await servicio.dispose();
      await bd.close();
    },
  );
}
