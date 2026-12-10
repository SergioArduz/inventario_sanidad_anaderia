import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_usuarios.dart';
import '../database/base_de_datos.dart';

final class RepositorioUsuariosDrift implements RepositorioUsuarios {
  RepositorioUsuariosDrift(this._bd);

  final BaseDeDatos _bd;

  void _validar(Usuario usuario) {
    if (usuario.nombre.trim().isEmpty ||
        usuario.apellido.trim().isEmpty ||
        usuario.estado.trim().isEmpty ||
        usuario.rolGeneral.trim().isEmpty) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'El nombre, apellido, estado y rol son obligatorios.',
      );
    }
  }

  @override
  Future<Usuario> crear(Usuario usuario) async {
    _validar(usuario);
    try {
      return await _bd
          .into(_bd.usuarios)
          .insertReturning(
            UsuariosCompanion.insert(
              idUsuario: const Uuid().v4(),
              nombre: usuario.nombre.trim(),
              apellido: usuario.apellido.trim(),
              telefono: Value(usuario.telefono),
              estado: usuario.estado.trim(),
              rolGeneral: usuario.rolGeneral.trim(),
              fechaActualizacion: DateTime.now().toUtc(),
            ),
          );
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la usuario.',
      );
    }
  }

  @override
  Future<Usuario?> obtener(String id) async {
    try {
      return await (_bd.select(
            _bd.usuarios,
          )..where((f) => f.idUsuario.equals(id) & f.fechaEliminacion.isNull()))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la usuario.',
      );
    }
  }

  @override
  Future<List<Usuario>> listar() async {
    try {
      return await (_bd.select(_bd.usuarios)
            ..where((f) => f.fechaEliminacion.isNull())
            ..orderBy([(f) => OrderingTerm.asc(f.nombre)]))
          .get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las usuarios.',
      );
    }
  }

  @override
  Future<Usuario> actualizar(Usuario usuario) async {
    _validar(usuario);
    try {
      return await _bd.transaction(() async {
        final cantidad =
            await (_bd.update(_bd.usuarios)..where(
                  (f) =>
                      f.idUsuario.equals(usuario.idUsuario) &
                      f.fechaEliminacion.isNull(),
                ))
                .write(
                  UsuariosCompanion(
                    nombre: Value(usuario.nombre.trim()),
                    apellido: Value(usuario.apellido.trim()),
                    telefono: Value(usuario.telefono),
                    estado: Value(usuario.estado.trim()),
                    rolGeneral: Value(usuario.rolGeneral.trim()),
                    estadoSync: const Value('pendiente'),
                    fechaActualizacion: Value(DateTime.now().toUtc()),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La usuario no existe.',
          );
        }
        return (await obtener(usuario.idUsuario))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la usuario.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      await _bd.transaction(() async {
        final asignaciones =
            await (_bd.select(_bd.asignacionesFinca)..where(
                  (a) => a.idUsuario.equals(id) & a.fechaEliminacion.isNull(),
                ))
                .get();
        if (asignaciones.isNotEmpty) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El usuario tiene asignaciones vigentes.',
          );
        }
        final ahora = DateTime.now().toUtc();
        final cantidad =
            await (_bd.update(_bd.usuarios)..where(
                  (f) => f.idUsuario.equals(id) & f.fechaEliminacion.isNull(),
                ))
                .write(
                  UsuariosCompanion(
                    fechaEliminacion: Value(ahora),
                    fechaActualizacion: Value(ahora),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La usuario no existe.',
          );
        }
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la usuario.',
      );
    }
  }
}
