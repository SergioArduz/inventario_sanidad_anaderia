import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_jornadas.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioJornadasDrift implements RepositorioJornadas {
  RepositorioJornadasDrift(this._bd);
  final BaseDeDatos _bd;

  Future<void> _validar(JornadaSanitaria j) async {
    if ([
      j.idFinca,
      j.idUsuarioResponsable,
      j.tipoAtencion,
    ].any((s) => s.trim().isEmpty)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Completa la finca, el responsable y el tipo de atención.',
      );
    }
    final finca =
        await (_bd.select(_bd.fincas)..where(
              (f) => f.idFinca.equals(j.idFinca) & f.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final responsable =
        await (_bd.select(_bd.usuarios)..where(
              (u) =>
                  u.idUsuario.equals(j.idUsuarioResponsable) &
                  u.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    if (finca == null || responsable == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.referenciaInexistente,
        'La finca o el responsable no existe.',
      );
    }
  }

  @override
  Future<JornadaSanitaria> crear(JornadaSanitaria j) async {
    try {
      return await _bd.transaction(() async {
        await _validar(j);
        return _bd
            .into(_bd.jornadasSanitarias)
            .insertReturning(
              JornadasSanitariasCompanion.insert(
                idJornada: const Uuid().v4(),
                idFinca: j.idFinca,
                idUsuarioResponsable: j.idUsuarioResponsable,
                tipoAtencion: j.tipoAtencion.trim(),
                fechaJornada: j.fechaJornada,
                motivo: Value(j.motivo),
                observaciones: Value(j.observaciones),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la jornada.',
      );
    }
  }

  @override
  Future<JornadaSanitaria?> obtener(String id) async {
    try {
      return await (_bd.select(
            _bd.jornadasSanitarias,
          )..where((j) => j.idJornada.equals(id) & j.fechaEliminacion.isNull()))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la jornada.',
      );
    }
  }

  @override
  Future<List<JornadaSanitaria>> listar({String? idFinca}) async {
    try {
      final consulta = _bd.select(_bd.jornadasSanitarias)
        ..where((j) => j.fechaEliminacion.isNull());
      if (idFinca != null) {
        consulta.where((j) => j.idFinca.equals(idFinca));
      }
      consulta.orderBy([(j) => OrderingTerm.desc(j.fechaJornada)]);
      return await consulta.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las jornadas.',
      );
    }
  }

  @override
  Future<JornadaSanitaria> actualizar(JornadaSanitaria j) async {
    try {
      return await _bd.transaction(() async {
        await _validar(j);
        final atenciones =
            await (_bd.select(_bd.atencionesAnimal)..where(
                  (a) =>
                      a.idJornada.equals(j.idJornada) &
                      a.fechaEliminacion.isNull(),
                ))
                .get();
        for (final atencion in atenciones) {
          await ValidacionHistorial(_bd).validarUbicacion(
            atencion.idAnimal,
            j.idFinca,
            atencion.fechaRealizacion ?? j.fechaJornada,
          );
        }
        final cantidad =
            await (_bd.update(_bd.jornadasSanitarias)..where(
                  (fila) =>
                      fila.idJornada.equals(j.idJornada) &
                      fila.fechaEliminacion.isNull(),
                ))
                .write(
                  JornadasSanitariasCompanion(
                    idFinca: Value(j.idFinca),
                    idUsuarioResponsable: Value(j.idUsuarioResponsable),
                    tipoAtencion: Value(j.tipoAtencion.trim()),
                    fechaJornada: Value(j.fechaJornada),
                    motivo: Value(j.motivo),
                    observaciones: Value(j.observaciones),
                    estadoSync: const Value('pendiente'),
                    fechaActualizacion: Value(DateTime.now().toUtc()),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La jornada no existe.',
          );
        }
        return (await obtener(j.idJornada))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la jornada.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      await _bd.transaction(() async {
        final atenciones =
            await (_bd.select(_bd.atencionesAnimal)..where(
                  (a) => a.idJornada.equals(id) & a.fechaEliminacion.isNull(),
                ))
                .get();
        if (atenciones.isNotEmpty) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'La jornada tiene atenciones registradas.',
          );
        }
        final ahora = DateTime.now().toUtc();
        final cantidad =
            await (_bd.update(_bd.jornadasSanitarias)..where(
                  (j) => j.idJornada.equals(id) & j.fechaEliminacion.isNull(),
                ))
                .write(
                  JornadasSanitariasCompanion(
                    fechaEliminacion: Value(ahora),
                    fechaActualizacion: Value(ahora),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La jornada no existe.',
          );
        }
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la jornada.',
      );
    }
  }
}
