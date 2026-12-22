import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_eventos_reproductivos.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioEventosReproductivosDrift
    implements RepositorioEventosReproductivos {
  RepositorioEventosReproductivosDrift(this._bd);
  final BaseDeDatos _bd;

  Future<void> _validar(EventoReproductivo e) async {
    if ([
          e.idHembra,
          e.idFinca,
          e.idUsuarioResponsable,
          e.tipoEvento,
          e.precisionFecha,
        ].any((s) => s.trim().isEmpty) ||
        (e.fechaProbableParto != null &&
            e.fechaProbableParto!.isBefore(e.fechaEvento))) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa los datos obligatorios y las fechas del evento.',
      );
    }
    final animal =
        await (_bd.select(_bd.animales)..where(
              (a) =>
                  a.idAnimal.equals(e.idHembra) & a.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final finca =
        await (_bd.select(_bd.fincas)..where(
              (f) => f.idFinca.equals(e.idFinca) & f.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final usuario =
        await (_bd.select(_bd.usuarios)..where(
              (u) =>
                  u.idUsuario.equals(e.idUsuarioResponsable) &
                  u.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    if (animal == null || finca == null || usuario == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.referenciaInexistente,
        'La hembra, la finca o el responsable no existe.',
      );
    }
    if (animal.sexo.trim().toLowerCase() != 'hembra' ||
        (animal.fechaNacimiento != null &&
            e.fechaEvento.isBefore(animal.fechaNacimiento!))) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'El evento requiere una hembra y una fecha posterior a su nacimiento.',
      );
    }
    await ValidacionHistorial(_bd)
        .validarUbicacion(e.idHembra, e.idFinca, e.fechaEvento);
  }

  @override
  Future<EventoReproductivo> crear(EventoReproductivo e) async {
    try {
      return await _bd.transaction(() async {
        await _validar(e);
        return _bd
            .into(_bd.eventosReproductivos)
            .insertReturning(
              EventosReproductivosCompanion.insert(
                idEvento: const Uuid().v4(),
                idHembra: e.idHembra,
                idFinca: e.idFinca,
                idUsuarioResponsable: e.idUsuarioResponsable,
                tipoEvento: e.tipoEvento.trim(),
                fechaEvento: e.fechaEvento,
                precisionFecha: e.precisionFecha.trim(),
                fechaProbableParto: Value(e.fechaProbableParto),
                observaciones: Value(e.observaciones),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar el evento.',
      );
    }
  }

  @override
  Future<EventoReproductivo?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.eventosReproductivos)
            ..where((e) => e.idEvento.equals(id) & e.fechaEliminacion.isNull()))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el evento.',
      );
    }
  }

  @override
  Future<List<EventoReproductivo>> listar({String? idHembra}) async {
    try {
      final q = _bd.select(_bd.eventosReproductivos)
        ..where((e) => e.fechaEliminacion.isNull());
      if (idHembra != null) {
        q.where((e) => e.idHembra.equals(idHembra));
      }
      q.orderBy([(e) => OrderingTerm.desc(e.fechaEvento)]);
      return await q.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar los eventos.',
      );
    }
  }

  @override
  Future<EventoReproductivo> actualizar(EventoReproductivo e) async {
    try {
      return await _bd.transaction(() async {
        await _validar(e);
        final anterior = await obtener(e.idEvento);
        if (anterior == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El evento no existe.',
          );
        }
        final crias =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idPartoOrigen.equals(e.idEvento) &
                      a.fechaEliminacion.isNull(),
                ))
                .get();
        if (crias.isNotEmpty &&
            (e.tipoEvento.trim().toLowerCase() != 'parto' ||
                e.idHembra != anterior.idHembra ||
                e.idFinca != anterior.idFinca ||
                e.fechaEvento.year != anterior.fechaEvento.year ||
                e.fechaEvento.month != anterior.fechaEvento.month ||
                e.fechaEvento.day != anterior.fechaEvento.day)) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El parto tiene crías vinculadas y no se pueden modificar esos datos.',
          );
        }
        await (_bd.update(_bd.eventosReproductivos)..where(
              (x) =>
                  x.idEvento.equals(e.idEvento) & x.fechaEliminacion.isNull(),
            ))
            .write(
              EventosReproductivosCompanion(
                idHembra: Value(e.idHembra),
                idFinca: Value(e.idFinca),
                idUsuarioResponsable: Value(e.idUsuarioResponsable),
                tipoEvento: Value(e.tipoEvento.trim()),
                fechaEvento: Value(e.fechaEvento),
                precisionFecha: Value(e.precisionFecha.trim()),
                fechaProbableParto: Value(e.fechaProbableParto),
                observaciones: Value(e.observaciones),
                estadoSync: const Value('pendiente'),
                fechaActualizacion: Value(DateTime.now().toUtc()),
              ),
            );
        return (await obtener(e.idEvento))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar el evento.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      await _bd.transaction(() async {
        final crias =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idPartoOrigen.equals(id) & a.fechaEliminacion.isNull(),
                ))
                .get();
        if (crias.isNotEmpty) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El parto tiene crías vinculadas.',
          );
        }
        final ahora = DateTime.now().toUtc();
        final cantidad =
            await (_bd.update(_bd.eventosReproductivos)..where(
                  (e) => e.idEvento.equals(id) & e.fechaEliminacion.isNull(),
                ))
                .write(
                  EventosReproductivosCompanion(
                    fechaEliminacion: Value(ahora),
                    fechaActualizacion: Value(ahora),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El evento no existe.',
          );
        }
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar el evento.',
      );
    }
  }
}
