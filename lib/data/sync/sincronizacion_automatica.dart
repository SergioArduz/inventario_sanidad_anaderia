import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show ResultSetImplementation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

import '../../presentation/animales/animales_view_model.dart';
import 'sincronizador_relacional.dart';
import '../local/database/base_de_datos.dart';

final sincronizacionAutomaticaProvider = Provider<SincronizacionAutomatica>((
  ref,
) {
  final servicio = SincronizacionAutomatica(ref.read(baseDeDatosProvider));
  ref.onDispose(servicio.dispose);
  return servicio;
});

class SincronizacionAutomatica {
  SincronizacionAutomatica(
    this.bd, {
    Stream<List<ConnectivityResult>>? conexion,
    this.intervaloConsulta = const Duration(seconds: 30),
  }) : _cambiosConexion = conexion ?? Connectivity().onConnectivityChanged;
  final BaseDeDatos bd;
  final Duration intervaloConsulta;
  final _storage = const FlutterSecureStorage();
  final estado = ValueNotifier<String>('Comprobando sincronización...');
  final Stream<List<ConnectivityResult>> _cambiosConexion;
  StreamSubscription<List<ConnectivityResult>>? _conexion;
  StreamSubscription? _cambiosLocales;
  Timer? _reintento;
  Timer? _esperaCambios;
  Timer? _consultaPeriodica;
  Future<int?>? _enCurso;
  String? _pendientesAnteriores;
  bool _iniciado = false;
  bool _cerrado = false;

  void iniciar() {
    if (_iniciado) return;
    _iniciado = true;
    _consultaPeriodica = Timer.periodic(intervaloConsulta, (_) {
      unawaited(intentar());
    });
    _conexion = _cambiosConexion.listen((resultados) {
      if (!resultados.contains(ConnectivityResult.none)) {
        unawaited(intentar());
      }
    });
    final tablas = <ResultSetImplementation<dynamic, dynamic>>{
      bd.animales,
      bd.movimientosInventario,
      bd.jornadasSanitarias,
      bd.atencionesAnimal,
      bd.eventosReproductivos,
      bd.ordenos,
      bd.evidenciasFotograficas,
    };
    final consultas = <(String, String)>[
      ('animales', 'id_animal'),
      ('movimientos_inventario', 'id_movimiento'),
      ('jornadas_sanitarias', 'id_jornada'),
      ('atenciones_animal', 'id_atencion'),
      ('eventos_reproductivos', 'id_evento'),
      ('ordenos', 'id_ordeno'),
      ('evidencias_fotograficas', 'id_evidencia'),
    ];
    final sql = consultas
        .map(
          (tabla) =>
              "SELECT '${tabla.$1}' AS tabla, ${tabla.$2} AS id, fecha_actualizacion AS fecha "
              "FROM ${tabla.$1} WHERE estado_sync = 'pendiente'",
        )
        .join(' UNION ALL ');
    _cambiosLocales = bd
        .customSelect('$sql ORDER BY tabla, id', readsFrom: tablas)
        .watch()
        .listen((filas) {
          final firma = jsonEncode(filas.map((fila) => fila.data).toList());
          if (_pendientesAnteriores == firma) return;
          _pendientesAnteriores = firma;
          _esperaCambios?.cancel();
          if (filas.isNotEmpty) {
            _esperaCambios = Timer(const Duration(milliseconds: 500), intentar);
          }
        });
    unawaited(intentar());
  }

  Future<int?> configurar(String url, String token, String finca) async {
    if (url.trim().isEmpty || token.trim().isEmpty || finca.trim().isEmpty) {
      throw const FormatException(
        'Completa la dirección, la finca y la clave de acceso.',
      );
    }
    final direccion = Uri.tryParse(url.trim());
    if (direccion == null ||
        !['http', 'https'].contains(direccion.scheme) ||
        direccion.host.isEmpty ||
        !RegExp(r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
            .hasMatch(finca.trim())) {
      throw const FormatException(
        'Revisa la dirección de la API y el UUID de la finca.',
      );
    }
    final anterior = _enCurso;
    if (anterior != null) {
      try {
        await anterior;
      } catch (_) {
        // La nueva configuración puede corregir un fallo anterior.
      }
    }
    final datos = jsonEncode({
      'url': url.trim(),
      'token': token.trim(),
      'finca': finca.trim(),
    });
    await _storage.write(key: 'sincronizacion', value: datos);
    try {
      return await sincronizar();
    } catch (_) {
      if (!_cerrado) {
        _reintento?.cancel();
        _reintento = Timer(const Duration(minutes: 2), intentar);
      }
      rethrow;
    }
  }

  Future<int?> sincronizar() {
    if (_enCurso != null) return _enCurso!;
    final futuro = _ejecutar();
    _enCurso = futuro;
    return futuro.whenComplete(() => _enCurso = null);
  }

  Future<int?> _ejecutar() async {
    final texto = await _storage.read(key: 'sincronizacion');
    if (texto == null) {
      estado.value = 'Configura el acceso al servidor para sincronizar.';
      return null;
    }
    estado.value = 'Sincronizando...';
    final datos = jsonDecode(texto) as Map<String, dynamic>;
    final resultado = await SincronizadorRelacional(
      bd,
      datos['url'] as String,
      token: datos['token'] as String,
      finca: datos['finca'] as String,
    ).sincronizar();
    estado.value = 'Sincronización completada.';
    return resultado;
  }

  Future<void> intentar() async {
    if (_cerrado) return;
    _reintento?.cancel();
    if (_enCurso != null) {
      try {
        await _enCurso;
      } catch (_) {}
      if (_cerrado) return;
    }
    try {
      await sincronizar();
    } catch (error) {
      if (error is FormatException) {
        const mensajes = {
          'La credencial no tiene acceso a la finca elegida.',
          'El servidor no confirmó la cuenta y finca seleccionadas.',
          'Los datos de este dispositivo ya están vinculados a otra cuenta, finca o servidor.',
          'Esta base contiene datos de otra finca. Se conservaron los cambios locales y se requiere revisar la base antes de sincronizar.',
          'Revisa las fichas con conflictos antes de sincronizar.',
          'Hay cambios en conflicto. Revisa las fichas señaladas antes de sincronizar.',
          'La sincronización requiere HTTPS.',
          'Dirección de API inválida.',
        };
        estado.value = mensajes.contains(error.message)
            ? error.message
            : 'No se pudieron procesar los datos de sincronización.';
      } else if (error is SocketException ||
          error is TimeoutException ||
          error is HttpException) {
        estado.value =
            'No se pudo conectar con el servidor. Se volverá a intentar.';
      } else {
        estado.value = 'No se pudo sincronizar. Se volverá a intentar.';
      }
      if (!_cerrado) _reintento = Timer(const Duration(minutes: 2), intentar);
    }
  }

  void dispose() {
    _cerrado = true;
    _reintento?.cancel();
    _esperaCambios?.cancel();
    _consultaPeriodica?.cancel();
    unawaited(_conexion?.cancel());
    unawaited(_cambiosLocales?.cancel());
  }
}
