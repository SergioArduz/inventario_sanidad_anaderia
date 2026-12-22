import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_ordenos.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioOrdenosDrift implements RepositorioOrdenos {
  RepositorioOrdenosDrift(this._bd);

  final BaseDeDatos _bd;

  void _validar(Ordeno ordeno) {
    if ([
          ordeno.idVaca,
          ordeno.idFinca,
          ordeno.idUsuarioResponsable,
          ordeno.turno,
        ].any((s) => s.trim().isEmpty) ||
        !ordeno.litros.isFinite ||
        ordeno.litros <= 0 ||
        ordeno.fecha.isAfter(DateTime.now())) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa la vaca, finca, responsable, fecha, turno y litros.',
      );
    }
  }

  Future<void> _validarReferencias(Ordeno ordeno) async {
    final vaca =
        await (_bd.select(_bd.animales)..where(
              (a) =>
                  a.idAnimal.equals(ordeno.idVaca) &
                  a.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final finca =
        await (_bd.select(_bd.fincas)..where(
              (f) =>
                  f.idFinca.equals(ordeno.idFinca) &
                  f.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    final usuario =
        await (_bd.select(_bd.usuarios)..where(
              (u) =>
                  u.idUsuario.equals(ordeno.idUsuarioResponsable) &
                  u.fechaEliminacion.isNull(),
            ))
            .getSingleOrNull();
    if (vaca == null || finca == null || usuario == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.referenciaInexistente,
        'La vaca, finca o responsable no existe.',
      );
    }
    if (vaca.fechaNacimiento != null &&
        ordeno.fecha.isBefore(vaca.fechaNacimiento!)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'El ordeño no puede ser anterior al nacimiento.',
      );
    }
    await ValidacionHistorial(_bd)
        .validarUbicacion(ordeno.idVaca, ordeno.idFinca, ordeno.fecha);
  }

  @override
  Future<Ordeno> crear(Ordeno ordeno) async {
    _validar(ordeno);
    try {
      return await _bd.transaction(() async {
        await _validarReferencias(ordeno);
        return _bd
            .into(_bd.ordenos)
            .insertReturning(
              OrdenosCompanion.insert(
                idOrdeno: const Uuid().v4(),
                idVaca: ordeno.idVaca,
                idFinca: ordeno.idFinca,
                idUsuarioResponsable: ordeno.idUsuarioResponsable,
                fecha: ordeno.fecha,
                turno: ordeno.turno.trim(),
                litros: ordeno.litros,
                observaciones: Value(ordeno.observaciones),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar el ordeño.',
      );
    }
  }

  @override
  Future<Ordeno?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.ordenos)
            ..where((o) => o.idOrdeno.equals(id) & o.fechaEliminacion.isNull()))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el ordeño.',
      );
    }
  }

  @override
  Future<List<Ordeno>> listar({
    String? idAnimal,
    DateTime? desde,
    DateTime? hasta,
  }) async {
    if (desde != null && hasta != null && desde.isAfter(hasta)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La fecha inicial debe ser anterior o igual a la final.',
      );
    }
    try {
      final consulta = _bd.select(_bd.ordenos)
        ..where((o) => o.fechaEliminacion.isNull());
      if (idAnimal != null) {
        consulta.where((o) => o.idVaca.equals(idAnimal));
      }
      if (desde != null) {
        consulta.where((o) => o.fecha.isBiggerOrEqualValue(desde));
      }
      if (hasta != null) {
        consulta.where((o) => o.fecha.isSmallerOrEqualValue(hasta));
      }
      consulta.orderBy([(o) => OrderingTerm.desc(o.fecha)]);
      return await consulta.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar los ordeños.',
      );
    }
  }

  @override
  Future<Ordeno> actualizar(Ordeno ordeno) async {
    _validar(ordeno);
    try {
      return await _bd.transaction(() async {
        if (await obtener(ordeno.idOrdeno) == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El ordeño no existe.',
          );
        }
        await _validarReferencias(ordeno);
        await (_bd.update(_bd.ordenos)..where(
              (o) =>
                  o.idOrdeno.equals(ordeno.idOrdeno) &
                  o.fechaEliminacion.isNull(),
            ))
            .write(
              OrdenosCompanion(
                idVaca: Value(ordeno.idVaca),
                idFinca: Value(ordeno.idFinca),
                idUsuarioResponsable: Value(ordeno.idUsuarioResponsable),
                fecha: Value(ordeno.fecha),
                turno: Value(ordeno.turno.trim()),
                litros: Value(ordeno.litros),
                observaciones: Value(ordeno.observaciones),
                estadoSync: const Value('pendiente'),
                fechaActualizacion: Value(DateTime.now().toUtc()),
              ),
            );
        return (await obtener(ordeno.idOrdeno))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar el ordeño.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      final ahora = DateTime.now().toUtc();
      final afectados =
          await (_bd.update(_bd.ordenos)..where(
                (o) => o.idOrdeno.equals(id) & o.fechaEliminacion.isNull(),
              ))
              .write(
                OrdenosCompanion(
                  fechaEliminacion: Value(ahora),
                  fechaActualizacion: Value(ahora),
                  estadoSync: const Value('pendiente'),
                ),
              );
      if (afectados == 0) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'El ordeño no existe.',
        );
      }
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar el ordeño.',
      );
    }
  }
}
