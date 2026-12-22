import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_fincas.dart';
import '../database/base_de_datos.dart';

final class RepositorioFincasDrift implements RepositorioFincas {
  RepositorioFincasDrift(this._bd);

  final BaseDeDatos _bd;

  void _validar(Finca finca) {
    if (finca.nombre.trim().isEmpty || finca.municipio.trim().isEmpty) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'El nombre y el municipio son obligatorios.',
      );
    }
  }

  @override
  Future<Finca> crear(Finca finca) async {
    _validar(finca);
    try {
      return await _bd
          .into(_bd.fincas)
          .insertReturning(
            FincasCompanion.insert(
              idFinca: const Uuid().v4(),
              nombre: finca.nombre.trim(),
              municipio: finca.municipio.trim(),
              comunidad: Value(finca.comunidad),
              descripcion: Value(finca.descripcion),
              fechaActualizacion: DateTime.now().toUtc(),
            ),
          );
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la finca.',
      );
    }
  }

  @override
  Future<Finca?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.fincas)
            ..where((f) => f.idFinca.equals(id) & f.fechaEliminacion.isNull()))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la finca.',
      );
    }
  }

  @override
  Future<List<Finca>> listar() async {
    try {
      return await (_bd.select(_bd.fincas)
            ..where((f) => f.fechaEliminacion.isNull())
            ..orderBy([(f) => OrderingTerm.asc(f.nombre)]))
          .get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las fincas.',
      );
    }
  }

  @override
  Future<Finca> actualizar(Finca finca) async {
    _validar(finca);
    try {
      return await _bd.transaction(() async {
        final cantidad =
            await (_bd.update(_bd.fincas)..where(
                  (f) =>
                      f.idFinca.equals(finca.idFinca) &
                      f.fechaEliminacion.isNull(),
                ))
                .write(
                  FincasCompanion(
                    nombre: Value(finca.nombre.trim()),
                    municipio: Value(finca.municipio.trim()),
                    comunidad: Value(finca.comunidad),
                    descripcion: Value(finca.descripcion),
                    estadoSync: const Value('pendiente'),
                    fechaActualizacion: Value(DateTime.now().toUtc()),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La finca no existe.',
          );
        }
        return (await obtener(finca.idFinca))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la finca.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      await _bd.transaction(() async {
        final animales =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.idFincaActual.equals(id) & a.fechaEliminacion.isNull(),
                ))
                .get();
        final asignaciones =
            await (_bd.select(_bd.asignacionesFinca)..where(
                  (a) => a.idFinca.equals(id) & a.fechaEliminacion.isNull(),
                ))
                .get();
        if (animales.isNotEmpty || asignaciones.isNotEmpty) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'La finca tiene animales o asignaciones vigentes.',
          );
        }
        final ahora = DateTime.now().toUtc();
        final cantidad =
            await (_bd.update(_bd.fincas)..where(
                  (f) => f.idFinca.equals(id) & f.fechaEliminacion.isNull(),
                ))
                .write(
                  FincasCompanion(
                    fechaEliminacion: Value(ahora),
                    fechaActualizacion: Value(ahora),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La finca no existe.',
          );
        }
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la finca.',
      );
    }
  }
}
