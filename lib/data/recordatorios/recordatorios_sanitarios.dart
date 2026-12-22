import 'dart:async';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../local/database/base_de_datos.dart';

/// Reconstruye las alarmas desde SQLite; no necesita conexión de red.
class RecordatoriosSanitarios {
  RecordatoriosSanitarios(this.bd, {FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final BaseDeDatos bd;
  final FlutterLocalNotificationsPlugin _plugin;
  StreamSubscription<dynamic>? _suscripcion;
  Future<void> _cola = Future.value();
  Future<void>? _inicializacion;

  Future<void> inicializar() => _inicializacion ??= _iniciar();

  Future<void> _iniciar() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(
      tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier),
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _suscripcion = bd.select(bd.atencionesAnimal).watch().listen((_) {
      unawaited(
        reconciliar().catchError((Object error) {
          debugPrint('Error al actualizar recordatorios: $error');
        }),
      );
    });
    await reconciliar();
  }

  Future<bool> solicitarPermiso() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    await inicializar();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<void> reconciliar() {
    final siguiente = _cola
        .catchError((Object _) {})
        .then((_) => _reconciliar());
    _cola = siguiente;
    return siguiente;
  }

  Future<void> _reconciliar() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final pendientes =
        await (bd.select(bd.atencionesAnimal)..where(
              (a) =>
                  a.estadoAtencion.equals('pendiente') &
                  a.fechaEliminacion.isNull() &
                  a.fechaProximaIndicada.isNotNull(),
            ))
            .get();
    final ids = pendientes.map((a) => a.idAtencion).toSet();
    final existentes = await bd
        .customSelect('SELECT id, id_atencion FROM recordatorios_locales')
        .get();
    for (final fila in existentes) {
      if (!ids.contains(fila.read<String>('id_atencion'))) {
        await _plugin.cancel(id: fila.read<int>('id'));
        await bd.customStatement(
          'DELETE FROM recordatorios_locales WHERE id = ?',
          [fila.read<int>('id')],
        );
      }
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (await android?.areNotificationsEnabled() != true) return;
    for (final atencion in pendientes) {
      final fecha = atencion.fechaProximaIndicada!;
      final ahora = tz.TZDateTime.now(tz.local);
      var aviso = tz.TZDateTime(
        tz.local,
        fecha.year,
        fecha.month,
        fecha.day,
        9,
      );
      final inmediato = aviso.isBefore(ahora);
      if (inmediato &&
          (fecha.year != ahora.year ||
              fecha.month != ahora.month ||
              fecha.day != ahora.day)) {
        continue;
      }
      await bd.customStatement(
        'INSERT OR IGNORE INTO recordatorios_locales (id_atencion) VALUES (?)',
        [atencion.idAtencion],
      );
      final fila = await bd
          .customSelect(
            'SELECT id, aviso_inmediato_fecha FROM recordatorios_locales WHERE id_atencion = ?',
            variables: [drift.Variable<String>(atencion.idAtencion)],
          )
          .getSingle();
      final dia = '${fecha.year}-${fecha.month}-${fecha.day}';
      if (aviso.isBefore(ahora)) {
        if (fila.readNullable<String>('aviso_inmediato_fecha') == dia) continue;
        aviso = ahora.add(const Duration(seconds: 5));
      }
      await _plugin.zonedSchedule(
        id: fila.read<int>('id'),
        title: 'Atención sanitaria pendiente',
        body: 'Hay una atención sanitaria pendiente. Abre la aplicación para revisar la ficha.',
        scheduledDate: aviso,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'sanidad_pendiente',
            'Atenciones sanitarias',
            channelDescription: 'Recordatorios de atenciones pendientes',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: atencion.idAtencion,
      );
      if (inmediato) {
        await bd.customStatement(
          'UPDATE recordatorios_locales SET aviso_inmediato_fecha = ? WHERE id = ?',
          [dia, fila.read<int>('id')],
        );
      }
    }
  }

  Future<void> dispose() async {
    await _suscripcion?.cancel();
    await _cola.catchError((Object _) {});
  }
}
