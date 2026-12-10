import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_movimientos.dart';
import '../database/base_de_datos.dart';
import 'repositorio_atenciones_drift.dart';
import 'repositorio_jornadas_drift.dart';
import 'repositorio_eventos_reproductivos_drift.dart';
import 'repositorio_ordenos_drift.dart';
import 'validacion_historial.dart';

final class RepositorioMovimientosDrift implements RepositorioMovimientos {
  RepositorioMovimientosDrift(this._bd);
  final BaseDeDatos _bd;

  @override
  Future<List<MovimientoInventario>> detectarFechasEmpatadas({
    String? idAnimal,
  }) async {
    final movimientos = await listar(idAnimal: idAnimal);
    final grupos = <(String, int), List<MovimientoInventario>>{};
    for (final movimiento in movimientos) {
      final clave = (
        movimiento.idAnimal,
        movimiento.fechaMovimiento.toUtc().microsecondsSinceEpoch,
      );
      (grupos[clave] ??= []).add(movimiento);
    }
    return grupos.values
        .where((grupo) => grupo.length > 1)
        .expand((grupo) => grupo)
        .toList();
  }

  /// Reproduce el historial sin modificar los movimientos posteriores.
  String _validarSecuencia(List<MovimientoInventario> movimientos) =>
      ValidacionHistorial.validarSecuencia(movimientos);

  @override
  Future<MovimientoInventario> trasladar({
    required String idAnimal,
    required String idFincaDestino,
    required String idUsuarioResponsable,
    required DateTime fechaMovimiento,
    String? observaciones,
  }) async {
    if ([
          idAnimal,
          idFincaDestino,
          idUsuarioResponsable,
        ].any((s) => s.trim().isEmpty) ||
        fechaMovimiento.isAfter(DateTime.now())) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa el animal, la finca, el responsable y la fecha.',
      );
    }
    try {
      return await _bd.transaction(() async {
        final animal =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idAnimal.equals(idAnimal) & a.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final destino =
            await (_bd.select(_bd.fincas)..where(
                  (f) =>
                      f.idFinca.equals(idFincaDestino) &
                      f.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final usuario =
            await (_bd.select(_bd.usuarios)..where(
                  (u) =>
                      u.idUsuario.equals(idUsuarioResponsable) &
                      u.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (animal == null || destino == null || usuario == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal, la finca o el responsable no existe.',
          );
        }
        final historial = await listar(idAnimal: idAnimal);
        if (animal.idFincaActual == idFincaDestino ||
            historial.any(
              (m) =>
                  m.tipoMovimiento == 'venta' ||
                  m.tipoMovimiento == 'muerte' ||
                  !fechaMovimiento.isAfter(m.fechaMovimiento),
            )) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'Revisa la finca de destino y el historial del animal.',
          );
        }
        _validarSecuencia(historial);
        final ahora = DateTime.now().toUtc();
        final movimiento = await _bd
            .into(_bd.movimientosInventario)
            .insertReturning(
              MovimientosInventarioCompanion.insert(
                idMovimiento: const Uuid().v4(),
                idAnimal: idAnimal,
                idFincaOrigen: Value(animal.idFincaActual),
                idFincaDestino: Value(idFincaDestino),
                idUsuarioResponsable: idUsuarioResponsable,
                tipoMovimiento: 'traslado',
                fechaMovimiento: fechaMovimiento,
                observaciones: Value(observaciones),
                fechaActualizacion: ahora,
              ),
            );
        await ValidacionHistorial(_bd).validarActividades(idAnimal);
        await (_bd.update(
          _bd.animales,
        )..where((a) => a.idAnimal.equals(idAnimal))).write(
          AnimalesCompanion(
            idFincaActual: Value(idFincaDestino),
            estadoSync: const Value('pendiente'),
            fechaActualizacion: Value(ahora),
          ),
        );
        return movimiento;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar el traslado.',
      );
    }
  }

  @override
  Future<MovimientoInventario?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.movimientosInventario)..where(
            (m) => m.idMovimiento.equals(id) & m.fechaEliminacion.isNull(),
          ))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el movimiento.',
      );
    }
  }

  @override
  Future<List<MovimientoInventario>> listar({String? idAnimal}) async {
    try {
      final q = _bd.select(_bd.movimientosInventario)
        ..where((m) => m.fechaEliminacion.isNull());
      if (idAnimal != null) {
        q.where((m) => m.idAnimal.equals(idAnimal));
      }
      q.orderBy([(m) => OrderingTerm.desc(m.fechaMovimiento)]);
      return await q.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar los movimientos.',
      );
    }
  }

  @override
  Future<MovimientoInventario> actualizarObservaciones(
    String id,
    String? observaciones,
  ) async {
    try {
      return await _bd.transaction(() async {
        final movimiento = await obtener(id);
        if (movimiento == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El movimiento no existe.',
          );
        }
        movimiento.observaciones = observaciones;
        return corregir(movimiento);
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar el movimiento.',
      );
    }
  }

  @override
  Future<MovimientoInventario> corregir(MovimientoInventario nuevo) async =>
      (await corregirConjunto([nuevo])).single;

  @override
  Future<List<MovimientoInventario>> corregirConjunto(
    List<MovimientoInventario> cambios, {
    List<JornadaSanitaria> jornadas = const [],
    List<AtencionAnimal> atenciones = const [],
    List<EventoReproductivo> eventos = const [],
    List<Ordeno> ordenos = const [],
  }) async {
    if (cambios.isEmpty ||
        cambios.map((m) => m.idMovimiento).toSet().length != cambios.length) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Indica movimientos distintos para corregir.',
      );
    }
    try {
      return await _bd.transaction(() async {
        final originales = <MovimientoInventario>[];
        for (final cambio in cambios) {
          final original = await obtener(cambio.idMovimiento);
          if (original == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.referenciaInexistente,
              'Uno de los movimientos no existe.',
            );
          }
          originales.add(original);
        }
        final idAnimal = originales.first.idAnimal;
        if (originales.any((m) => m.idAnimal != idAnimal) ||
            cambios.any((m) => m.idAnimal != idAnimal)) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'Los movimientos deben pertenecer al mismo animal.',
          );
        }
        final animal =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idAnimal.equals(idAnimal) & a.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (animal == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal no está disponible.',
          );
        }
        final historial = await listar(idAnimal: idAnimal);
        final indices = {
          for (final cambio in cambios) cambio.idMovimiento: cambio,
        };
        final secuencia = historial
            .map((m) => indices[m.idMovimiento] ?? m)
            .toList();
        for (var i = 0; i < cambios.length; i++) {
          final cambio = cambios[i];
          final original = originales[i];
          final ingresoOriginal = [
            'altaInicial',
            'compra',
            'nacimiento',
          ].contains(original.tipoMovimiento);
          final ingresoNuevo = [
            'altaInicial',
            'compra',
            'nacimiento',
          ].contains(cambio.tipoMovimiento);
          if (ingresoOriginal != ingresoNuevo ||
              cambio.fechaMovimiento.isAfter(DateTime.now()) ||
              (animal.fechaNacimiento != null &&
                  cambio.fechaMovimiento.isBefore(animal.fechaNacimiento!)) ||
              (ingresoNuevo &&
                  ((cambio.tipoMovimiento == 'nacimiento') !=
                      (animal.idPartoOrigen != null)))) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'El tipo o la fecha del movimiento no es válido para el animal.',
            );
          }
          final responsable =
              await (_bd.select(_bd.usuarios)..where(
                    (u) =>
                        u.idUsuario.equals(cambio.idUsuarioResponsable) &
                        u.fechaEliminacion.isNull(),
                  ))
                  .getSingleOrNull();
          if (responsable == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.referenciaInexistente,
              'El responsable no existe.',
            );
          }
          if (cambio.idFincaDestino != null) {
            final finca =
                await (_bd.select(_bd.fincas)..where(
                      (f) =>
                          f.idFinca.equals(cambio.idFincaDestino!) &
                          f.fechaEliminacion.isNull(),
                    ))
                    .getSingleOrNull();
            if (finca == null) {
              throw const ErrorRepositorio(
                CodigoErrorRepositorio.referenciaInexistente,
                'La finca de destino no existe.',
              );
            }
          }
          if (cambio.tipoMovimiento == 'nacimiento') {
            final parto =
                await (_bd.select(_bd.eventosReproductivos)..where(
                      (e) =>
                          e.idEvento.equals(animal.idPartoOrigen!) &
                          e.fechaEliminacion.isNull(),
                    ))
                    .getSingleOrNull();
            if (parto == null || parto.idFinca != cambio.idFincaDestino) {
              throw const ErrorRepositorio(
                CodigoErrorRepositorio.datosInvalidos,
                'El ingreso por nacimiento debe coincidir con la finca del parto.',
              );
            }
          }
        }
        final fincaFinal = _validarSecuencia(secuencia);
        await ValidacionHistorial.diferirDuranteCorreccion(
          () => _corregirActividades(
            idAnimal,
            secuencia,
            jornadas,
            atenciones,
            eventos,
            ordenos,
          ),
        );
        final ahora = DateTime.now().toUtc();
        for (final cambio in cambios) {
          await (_bd.update(_bd.movimientosInventario)..where(
                (m) =>
                    m.idMovimiento.equals(cambio.idMovimiento) &
                    m.fechaEliminacion.isNull(),
              ))
              .write(
                MovimientosInventarioCompanion(
                  idFincaOrigen: Value(cambio.idFincaOrigen),
                  idFincaDestino: Value(cambio.idFincaDestino),
                  idUsuarioResponsable: Value(cambio.idUsuarioResponsable),
                  tipoMovimiento: Value(cambio.tipoMovimiento),
                  fechaMovimiento: Value(cambio.fechaMovimiento),
                  observaciones: Value(cambio.observaciones),
                  estadoSync: const Value('pendiente'),
                  fechaActualizacion: Value(ahora),
                ),
              );
        }
        await (_bd.update(
          _bd.animales,
        )..where((a) => a.idAnimal.equals(idAnimal))).write(
          AnimalesCompanion(
            idFincaActual: Value(fincaFinal),
            estadoSync: const Value('pendiente'),
            fechaActualizacion: Value(ahora),
          ),
        );
        final resultados = <MovimientoInventario>[];
        for (final cambio in cambios) {
          resultados.add((await obtener(cambio.idMovimiento))!);
        }
        return resultados;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron corregir los movimientos.',
      );
    }
  }

  /// Las modificaciones de actividades son explícitas y se revierten si falla
  /// cualquier validación o escritura de la transacción principal.
  Future<void> _corregirActividades(
    String idAnimal,
    List<MovimientoInventario> secuencia,
    List<JornadaSanitaria> jornadas,
    List<AtencionAnimal> atenciones,
    List<EventoReproductivo> eventos,
    List<Ordeno> ordenos,
  ) async {
    final animalesAfectados = <String>{idAnimal};
    final jornadasCompartidas = <String>{};
    for (final jornada in jornadas) {
      final actual = await RepositorioJornadasDrift(_bd)
          .obtener(jornada.idJornada);
      if (actual == null) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'La jornada no existe.',
        );
      }
      final participantes =
          await (_bd.select(_bd.atencionesAnimal)..where(
                (a) =>
                    a.idJornada.equals(jornada.idJornada) &
                    a.fechaEliminacion.isNull(),
              ))
              .get();
      if (!participantes.any((a) => a.idAnimal == idAnimal)) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'La jornada no está vinculada al animal.',
        );
      }
      jornadasCompartidas.add(jornada.idJornada);
      animalesAfectados.addAll(participantes.map((a) => a.idAnimal));
      await RepositorioJornadasDrift(_bd).actualizar(jornada);
    }
    for (final atencion in atenciones) {
      final actual = await RepositorioAtencionesDrift(_bd)
          .obtener(atencion.idAtencion);
      if (actual == null ||
          actual.idAnimal != atencion.idAnimal ||
          (actual.idAnimal != idAnimal &&
              !jornadasCompartidas.contains(actual.idJornada))) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'La atención no pertenece al animal.',
        );
      }
      await RepositorioAtencionesDrift(_bd).actualizar(atencion);
    }
    for (final evento in eventos) {
      final actual = await RepositorioEventosReproductivosDrift(_bd)
          .obtener(evento.idEvento);
      if (actual == null ||
          actual.idHembra != idAnimal ||
          evento.idHembra != idAnimal) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'El evento reproductivo no pertenece al animal.',
        );
      }
      await RepositorioEventosReproductivosDrift(_bd).actualizar(evento);
    }
    for (final ordeno in ordenos) {
      final actual = await RepositorioOrdenosDrift(_bd)
          .obtener(ordeno.idOrdeno);
      if (actual == null ||
          actual.idVaca != idAnimal ||
          ordeno.idVaca != idAnimal) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'El ordeño no pertenece al animal.',
        );
      }
      await RepositorioOrdenosDrift(_bd).actualizar(ordeno);
    }

    for (final animalAfectado in animalesAfectados) {
      final historial = animalAfectado == idAnimal
          ? secuencia
          : await listar(idAnimal: animalAfectado);
      _validarSecuencia(historial);
      await _validarActividades(animalAfectado, historial);
    }
  }

  Future<void> _validarActividades(
    String idAnimal,
    List<MovimientoInventario> secuencia,
  ) =>
      ValidacionHistorial(_bd)
          .validarActividades(idAnimal, secuencia: secuencia);

  @override
  Future<void> eliminar(
    String id, {
    List<MovimientoInventario> movimientos = const [],
    List<JornadaSanitaria> jornadas = const [],
    List<AtencionAnimal> atenciones = const [],
    List<EventoReproductivo> eventos = const [],
    List<Ordeno> ordenos = const [],
  }) async {
    try {
      await _bd.transaction(() async {
        final movimiento = await obtener(id);
        if (movimiento == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El movimiento no existe.',
          );
        }
        final historial = await listar(idAnimal: movimiento.idAnimal);
        final restantes = historial.where((m) => m.idMovimiento != id).toList();
        final ahora = DateTime.now().toUtc();
        if ([
          'altaInicial',
          'compra',
          'nacimiento',
        ].contains(movimiento.tipoMovimiento)) {
          if (movimientos.isNotEmpty ||
              jornadas.isNotEmpty ||
              atenciones.isNotEmpty ||
              eventos.isNotEmpty ||
              ordenos.isNotEmpty) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'La anulación del ingreso no admite correcciones de actividades: el animal quedaría sin historial.',
            );
          }
          if (restantes.isNotEmpty) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'No se puede anular el ingreso mientras existan movimientos posteriores.',
            );
          }
          final referencias = await _bd.customSelect(
            '''
            SELECT 1 FROM atenciones_animal WHERE id_animal = ? AND fecha_eliminacion IS NULL
            UNION ALL SELECT 1 FROM eventos_reproductivos WHERE id_hembra = ? AND fecha_eliminacion IS NULL
            UNION ALL SELECT 1 FROM ordenos WHERE id_vaca = ? AND fecha_eliminacion IS NULL
            UNION ALL SELECT 1 FROM evidencias_fotograficas WHERE id_animal = ? AND fecha_eliminacion IS NULL
            LIMIT 1
          ''',
            variables: List.generate(
              4,
              (_) => Variable.withString(movimiento.idAnimal),
            ),
          ).get();
          if (referencias.isNotEmpty) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'El animal tiene registros asociados y no se puede anular su ingreso.',
            );
          }
          await (_bd.update(
            _bd.animales,
          )..where((a) => a.idAnimal.equals(movimiento.idAnimal))).write(
            AnimalesCompanion(
              fechaEliminacion: Value(ahora),
              fechaActualizacion: Value(ahora),
              estadoSync: const Value('pendiente'),
            ),
          );
        } else if (![
          'traslado',
          'venta',
          'muerte',
        ].contains(movimiento.tipoMovimiento)) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'Tipo de movimiento no admitido.',
          );
        } else {
          if (restantes.isEmpty ||
              movimientos.any(
                (m) =>
                    m.idMovimiento == id || m.idAnimal != movimiento.idAnimal,
              )) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'Las correcciones deben pertenecer al mismo animal y conservar su ingreso.',
            );
          }
          await (_bd.update(
            _bd.movimientosInventario,
          )..where((m) => m.idMovimiento.equals(id))).write(
            MovimientosInventarioCompanion(
              fechaEliminacion: Value(ahora),
              fechaActualizacion: Value(ahora),
              estadoSync: const Value('pendiente'),
            ),
          );
          final cambios = movimientos.isEmpty ? [restantes.first] : movimientos;
          await corregirConjunto(
            cambios,
            jornadas: jornadas,
            atenciones: atenciones,
            eventos: eventos,
            ordenos: ordenos,
          );
          final secuencia = await listar(idAnimal: movimiento.idAnimal);
          _validarSecuencia(secuencia);
          await _validarActividades(movimiento.idAnimal, secuencia);
          return;
        }
        await (_bd.update(
          _bd.movimientosInventario,
        )..where((m) => m.idMovimiento.equals(id))).write(
          MovimientosInventarioCompanion(
            fechaEliminacion: Value(ahora),
            fechaActualizacion: Value(ahora),
            estadoSync: const Value('pendiente'),
          ),
        );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo anular el movimiento.',
      );
    }
  }
}
