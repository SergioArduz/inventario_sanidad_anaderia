import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/registro_sanitario.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/recordatorios/recordatorios_sanitarios.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('programa sin red y recupera tras reabrir SQLite', (
    tester,
  ) async {
    const fase = String.fromEnvironment('FASE_RECORDATORIO');
    final dir = fase.isEmpty
        ? await Directory.systemTemp.createTemp('sanidad_')
        : Directory(
            '${(await getTemporaryDirectory()).path}/sanidad_prueba_reinicio',
          );
    if (fase == 'verificar') {
      final plugin = FlutterLocalNotificationsPlugin();
      final antes = (await plugin.pendingNotificationRequests()).firstWhere(
        (n) => n.id > 2000000000,
      );
      final bd = BaseDeDatos(
        NativeDatabase(File('${dir.path}/sanidad.sqlite')),
      );
      final servicio = RecordatoriosSanitarios(bd);
      await servicio.inicializar();
      final despues = (await plugin.pendingNotificationRequests()).firstWhere(
        (n) => n.id == antes.id,
      );
      expect(despues.payload, antes.payload);
      await plugin.cancel(id: despues.id);
      await servicio.dispose();
      await bd.close();
      await dir.delete(recursive: true);
      return;
    }
    await dir.create(recursive: true);
    final archivo = File('${dir.path}/sanidad.sqlite');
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
      proxima: fase == 'entrega'
          ? DateTime.now()
          : DateTime.now().add(const Duration(days: 2)),
    );
    await bd.customStatement(
      "INSERT INTO sqlite_sequence(name, seq) VALUES ('recordatorios_locales', 2000000000)",
    );
    var servicio = RecordatoriosSanitarios(bd);
    await servicio.inicializar();
    expect(await servicio.solicitarPermiso(), isTrue);
    await servicio.reconciliar();
    final plugin = FlutterLocalNotificationsPlugin();
    final primera = (await plugin.pendingNotificationRequests()).firstWhere(
      (n) => n.id > 2000000000,
    );
    await servicio.dispose();
    await bd.close();
    if (fase == 'entrega') {
      await Future<void>.delayed(const Duration(seconds: 30));
      expect(
        (await plugin.getActiveNotifications()).any((n) => n.id == primera.id),
        isTrue,
      );
      await plugin.cancel(id: primera.id);
      await dir.delete(recursive: true);
      return;
    }
    if (fase == 'preparar') return;
    bd = BaseDeDatos(NativeDatabase(archivo));
    servicio = RecordatoriosSanitarios(bd);
    await servicio.inicializar();
    final segunda = (await plugin.pendingNotificationRequests()).firstWhere(
      (n) => n.id == primera.id,
    );
    expect(segunda.id, primera.id);
    expect(segunda.payload, primera.payload);
    await plugin.cancel(id: segunda.id);
    await servicio.dispose();
    await bd.close();
    await dir.delete(recursive: true);
  });
}
