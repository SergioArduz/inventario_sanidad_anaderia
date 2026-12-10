import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_asignaciones.dart';
import '../database/base_de_datos.dart';

final class RepositorioAsignacionesDrift implements RepositorioAsignaciones {
  RepositorioAsignacionesDrift(this._bd);
  final BaseDeDatos _bd;

  Future<void> _validar(AsignacionFinca a) async {
    if ([
      a.idFinca,
      a.idUsuario,
      a.rolEnFinca,
      a.estado,
    ].any((s) => s.trim().isEmpty)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Completa los datos obligatorios.',
      );
    }
    final finca =
        await (_bd.select(_bd.fincas)..where(
              (f) => f.idFinca.equals(a.idFinca) & f.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final usuario =
        await (_bd.select(_bd.usuarios)..where(
              (u) =>
                  u.idUsuario.equals(a.idUsuario) & u.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    if (finca == null || usuario == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.referenciaInexistente,
        'La finca o el usuario no existe.',
      );
    }
  }

  @override
  Future<AsignacionFinca> crear(AsignacionFinca a) async {
    try {
      return await _bd.transaction(() async {
        await _validar(a);
        return _bd
            .into(_bd.asignacionesFinca)
            .insertReturning(
              AsignacionesFincaCompanion.insert(
                idAsignacion: const Uuid().v4(),
                idFinca: a.idFinca,
                idUsuario: a.idUsuario,
                rolEnFinca: a.rolEnFinca.trim(),
                fechaAsignacion: a.fechaAsignacion,
                estado: a.estado.trim(),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo guardar la asignación.',
      );
    }
  }

  @override
  Future<AsignacionFinca?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.asignacionesFinca)..where(
            (a) => a.idAsignacion.equals(id) & a.fechaEliminacion.isNull(),
          ))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la asignación.',
      );
    }
  }

  @override
  Future<List<AsignacionFinca>> listar({
    String? idFinca,
    String? idUsuario,
  }) async {
    try {
      final consulta = _bd.select(_bd.asignacionesFinca)
        ..where((a) => a.fechaEliminacion.isNull());
      if (idFinca != null) {
        consulta.where((a) => a.idFinca.equals(idFinca));
      }
      if (idUsuario != null) {
        consulta.where((a) => a.idUsuario.equals(idUsuario));
      }
      return await consulta.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las asignaciones.',
      );
    }
  }

  @override
  Future<AsignacionFinca> actualizar(AsignacionFinca a) async {
    try {
      return await _bd.transaction(() async {
        await _validar(a);
        final cantidad =
            await (_bd.update(_bd.asignacionesFinca)..where(
                  (f) =>
                      f.idAsignacion.equals(a.idAsignacion) &
                      f.fechaEliminacion.isNull(),
                ))
                .write(
                  AsignacionesFincaCompanion(
                    idFinca: Value(a.idFinca),
                    idUsuario: Value(a.idUsuario),
                    rolEnFinca: Value(a.rolEnFinca.trim()),
                    fechaAsignacion: Value(a.fechaAsignacion),
                    estado: Value(a.estado.trim()),
                    estadoSync: const Value('pendiente'),
                    fechaActualizacion: Value(DateTime.now().toUtc()),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La asignación no existe.',
          );
        }
        return (await obtener(a.idAsignacion))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la asignación.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      final ahora = DateTime.now().toUtc();
      final cantidad =
          await (_bd.update(_bd.asignacionesFinca)..where(
                (a) => a.idAsignacion.equals(id) & a.fechaEliminacion.isNull(),
              ))
              .write(
                AsignacionesFincaCompanion(
                  fechaEliminacion: Value(ahora),
                  fechaActualizacion: Value(ahora),
                  estadoSync: const Value('pendiente'),
                ),
              );
      if (cantidad == 0) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'La asignación no existe.',
        );
      }
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la asignación.',
      );
    }
  }
}
