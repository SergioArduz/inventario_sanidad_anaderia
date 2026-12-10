import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_animales.dart';
import '../database/base_de_datos.dart';

final class RepositorioAnimalesDrift implements RepositorioAnimales {
  RepositorioAnimalesDrift(this._bd, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  final BaseDeDatos _bd;
  final DateTime Function() _ahora;
  static const _uuid = Uuid();

  @override
  Future<Animal> registrarExistente({
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
  }) async {
    final codigo = codigoInterno.trim();
    final fechaRegistro = _ahora().toUtc();
    if ([
      idFinca,
      idUsuarioResponsable,
      codigo,
      sexo,
      categoria,
      precisionFechaNacimiento,
    ].any((valor) => valor.trim().isEmpty)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Completa la finca, el responsable y los datos obligatorios del animal.',
      );
    }
    if (fechaNacimiento != null && fechaNacimiento.isAfter(fechaRegistro)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La fecha de nacimiento no puede ser posterior al registro.',
      );
    }

    try {
      return await _bd.transaction(() async {
        final finca =
            await (_bd.select(_bd.fincas)..where(
                  (fila) =>
                      fila.idFinca.equals(idFinca) &
                      fila.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final responsable =
            await (_bd.select(_bd.usuarios)..where(
                  (fila) =>
                      fila.idUsuario.equals(idUsuarioResponsable) &
                      fila.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (finca == null || responsable == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La finca o el usuario responsable no está disponible.',
          );
        }

        final duplicado =
            await (_bd.select(_bd.animales)
                  ..where((fila) => fila.codigoInterno.equals(codigo)))
                .getSingleOrNull();
        if (duplicado != null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.codigoInternoDuplicado,
            'Ya existe un animal con ese código interno.',
          );
        }

        final animal = await _bd
            .into(_bd.animales)
            .insertReturning(
              AnimalesCompanion.insert(
                idAnimal: _uuid.v4(),
                idFincaActual: idFinca,
                codigoInterno: codigo,
                nombre: Value(nombre?.trim()),
                arete: Value(arete?.trim()),
                sexo: sexo.trim(),
                categoria: categoria.trim(),
                fechaNacimiento: Value(fechaNacimiento),
                precisionFechaNacimiento: precisionFechaNacimiento.trim(),
                fechaActualizacion: fechaRegistro,
              ),
            );

        // La ficha y su primer movimiento se confirman juntos.
        await _bd
            .into(_bd.movimientosInventario)
            .insert(
              MovimientosInventarioCompanion.insert(
                idMovimiento: _uuid.v4(),
                idAnimal: animal.idAnimal,
                idFincaDestino: Value(idFinca),
                idUsuarioResponsable: idUsuarioResponsable,
                tipoMovimiento: 'altaInicial',
                fechaMovimiento: fechaRegistro,
                fechaActualizacion: fechaRegistro,
              ),
            );
        return animal;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo guardar el animal y su movimiento inicial.',
      );
    }
  }
}
