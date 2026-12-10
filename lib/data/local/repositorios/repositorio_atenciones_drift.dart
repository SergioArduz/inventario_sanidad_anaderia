import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_atenciones.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioAtencionesDrift implements RepositorioAtenciones {
  RepositorioAtencionesDrift(this._bd);

  final BaseDeDatos _bd;

  void _validar(AtencionAnimal a) {
    if (a.idAnimal.trim().isEmpty ||
        a.idJornada.trim().isEmpty ||
        a.estadoAtencion.trim().isEmpty ||
        (a.fechaRealizacion != null &&
            a.fechaProximaIndicada != null &&
            a.fechaProximaIndicada!.isBefore(a.fechaRealizacion!))) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa el animal, la jornada, el estado y las fechas de atención.',
      );
    }
  }

  @override
  Future<AtencionAnimal> crear(AtencionAnimal atencion) async {
    _validar(atencion);
    final id = const Uuid().v4();
    try {
      return await _bd.transaction(() async {
        final animal =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idAnimal.equals(atencion.idAnimal) &
                      a.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final jornada =
            await (_bd.select(_bd.jornadasSanitarias)..where(
                  (j) =>
                      j.idJornada.equals(atencion.idJornada) &
                      j.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (animal == null || jornada == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal o la jornada no existe.',
          );
        }
        await ValidacionHistorial(_bd).validarUbicacion(
          atencion.idAnimal,
          jornada.idFinca,
          atencion.fechaRealizacion ?? jornada.fechaJornada,
        );
        return await _bd
            .into(_bd.atencionesAnimal)
            .insertReturning(
              AtencionesAnimalCompanion.insert(
                idAtencion: id,
                idJornada: atencion.idJornada,
                idAnimal: atencion.idAnimal,
                estadoAtencion: atencion.estadoAtencion.trim(),
                fechaRealizacion: Value(atencion.fechaRealizacion),
                producto: Value(atencion.producto),
                responsableAplicacion: Value(atencion.responsableAplicacion),
                fechaProximaIndicada: Value(atencion.fechaProximaIndicada),
                observaciones: Value(atencion.observaciones),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la atención.',
      );
    }
  }

  @override
  Future<AtencionAnimal?> obtener(String idAtencion) async {
    try {
      return await (_bd.select(_bd.atencionesAnimal)..where(
            (a) =>
                a.idAtencion.equals(idAtencion) & a.fechaEliminacion.isNull(),
          ))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la atención.',
      );
    }
  }

  @override
  Future<AtencionAnimal> actualizar(AtencionAnimal atencion) async {
    _validar(atencion);
    try {
      return await _bd.transaction(() async {
        if (await obtener(atencion.idAtencion) == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La atención no existe.',
          );
        }
        final animal =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idAnimal.equals(atencion.idAnimal) &
                      a.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final jornada =
            await (_bd.select(_bd.jornadasSanitarias)..where(
                  (j) =>
                      j.idJornada.equals(atencion.idJornada) &
                      j.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (animal == null || jornada == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal o la jornada no existe.',
          );
        }
        await ValidacionHistorial(_bd).validarUbicacion(
          atencion.idAnimal,
          jornada.idFinca,
          atencion.fechaRealizacion ?? jornada.fechaJornada,
        );
        final evidencias =
            await (_bd.select(_bd.evidenciasFotograficas)..where(
                  (e) =>
                      e.idAtencion.equals(atencion.idAtencion) &
                      e.fechaEliminacion.isNull(),
                ))
                .get();
        for (final evidencia in evidencias) {
          await ValidacionHistorial(_bd)
              .validarPeriodo(atencion.idAnimal, evidencia.fechaCaptura);
        }
        await (_bd.update(_bd.atencionesAnimal)..where(
              (a) =>
                  a.idAtencion.equals(atencion.idAtencion) &
                  a.fechaEliminacion.isNull(),
            ))
            .write(
              AtencionesAnimalCompanion(
                idJornada: Value(atencion.idJornada),
                idAnimal: Value(atencion.idAnimal),
                estadoAtencion: Value(atencion.estadoAtencion.trim()),
                fechaRealizacion: Value(atencion.fechaRealizacion),
                producto: Value(atencion.producto),
                responsableAplicacion: Value(atencion.responsableAplicacion),
                fechaProximaIndicada: Value(atencion.fechaProximaIndicada),
                observaciones: Value(atencion.observaciones),
                estadoSync: const Value('pendiente'),
                fechaActualizacion: Value(DateTime.now().toUtc()),
              ),
            );
        return (await obtener(atencion.idAtencion))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la atención.',
      );
    }
  }

  @override
  Future<void> eliminar(String idAtencion) async {
    try {
      await _bd.transaction(() async {
        final evidencias =
            await (_bd.select(_bd.evidenciasFotograficas)..where(
                  (e) =>
                      e.idAtencion.equals(idAtencion) &
                      e.fechaEliminacion.isNull(),
                ))
                .get();
        if (evidencias.isNotEmpty) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'La atención tiene evidencias asociadas.',
          );
        }
        final ahora = DateTime.now().toUtc();
        final cambios =
            await (_bd.update(_bd.atencionesAnimal)..where(
                  (a) =>
                      a.idAtencion.equals(idAtencion) &
                      a.fechaEliminacion.isNull(),
                ))
                .write(
                  AtencionesAnimalCompanion(
                    fechaEliminacion: Value(ahora),
                    fechaActualizacion: Value(ahora),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cambios == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La atención no existe.',
          );
        }
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la atención.',
      );
    }
  }

  @override
  Future<List<AtencionAnimal>> listarPorAnimal(String idAnimal) async {
    final consulta = _consultaBase(idAnimal)
      ..orderBy([(fila) => OrderingTerm.desc(fila.fechaActualizacion)]);
    return _leer(consulta);
  }

  @override
  Future<List<AtencionAnimal>> listarRealizadas({
    required String idAnimal,
    DateTime? desde,
    DateTime? hasta,
  }) async {
    final consulta = _consultaBase(idAnimal)
      ..where((fila) => fila.fechaRealizacion.isNotNull())
      ..orderBy([(fila) => OrderingTerm.desc(fila.fechaRealizacion)]);
    _filtrarFecha(
      consulta,
      _bd.atencionesAnimal.fechaRealizacion,
      desde,
      hasta,
    );
    return _leer(consulta);
  }

  @override
  Future<List<AtencionAnimal>> listarPendientes({
    required String idAnimal,
    DateTime? desde,
    DateTime? hasta,
  }) async {
    final consulta = _consultaBase(idAnimal)
      ..where((fila) => fila.estadoAtencion.equals('pendiente'))
      ..orderBy([
        (fila) => OrderingTerm.asc(fila.fechaProximaIndicada.isNull()),
        (fila) => OrderingTerm.asc(fila.fechaProximaIndicada),
      ]);
    _filtrarFecha(
      consulta,
      _bd.atencionesAnimal.fechaProximaIndicada,
      desde,
      hasta,
    );
    return _leer(consulta);
  }

  SimpleSelectStatement<$AtencionesAnimalTable, AtencionAnimal> _consultaBase(
    String idAnimal,
  ) {
    if (idAnimal.trim().isEmpty) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Selecciona un animal para consultar sus atenciones.',
      );
    }
    return _bd.select(_bd.atencionesAnimal)..where(
      (fila) => fila.idAnimal.equals(idAnimal) & fila.fechaEliminacion.isNull(),
    );
  }

  void _filtrarFecha(
    SimpleSelectStatement<$AtencionesAnimalTable, AtencionAnimal> consulta,
    Expression<DateTime> fecha,
    DateTime? desde,
    DateTime? hasta,
  ) {
    if (desde != null && hasta != null && desde.isAfter(hasta)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La fecha inicial debe ser anterior o igual a la fecha final.',
      );
    }
    if (desde != null) {
      consulta.where((_) => fecha.isBiggerOrEqualValue(desde));
    }
    if (hasta != null) {
      consulta.where((_) => fecha.isSmallerOrEqualValue(hasta));
    }
  }

  Future<List<AtencionAnimal>> _leer(
    SimpleSelectStatement<$AtencionesAnimalTable, AtencionAnimal> consulta,
  ) async {
    try {
      return await consulta.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las atenciones sanitarias.',
      );
    }
  }
}
