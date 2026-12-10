import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_evidencias.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioEvidenciasDrift implements RepositorioEvidencias {
  RepositorioEvidenciasDrift(this._bd);
  final BaseDeDatos _bd;

  Future<void> _validar(EvidenciaFotografica e) async {
    if ((e.idAnimal == null) == (e.idAtencion == null) ||
        (e.idAnimal != null && e.idAnimal!.trim().isEmpty) ||
        (e.idAtencion != null && e.idAtencion!.trim().isEmpty) ||
        (e.rutaLocal?.trim().isNotEmpty != true &&
            e.referenciaRemota?.trim().isNotEmpty != true)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Indica una imagen y exactamente un animal o una atención.',
      );
    }
    if (e.idAnimal != null) {
      final animal =
          await (_bd.select(_bd.animales)..where(
                (a) =>
                    a.idAnimal.equals(e.idAnimal!) &
                    a.fechaEliminacion.isNull(),
              ))
              .getSingleOrNull();
      if (animal == null) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'El animal no existe.',
        );
      }
      await ValidacionHistorial(_bd)
          .validarPeriodo(animal.idAnimal, e.fechaCaptura);
    } else {
      final atencion =
          await (_bd.select(_bd.atencionesAnimal)..where(
                (a) =>
                    a.idAtencion.equals(e.idAtencion!) &
                    a.fechaEliminacion.isNull(),
              ))
              .getSingleOrNull();
      if (atencion == null) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'La atención no existe.',
        );
      }
      await ValidacionHistorial(_bd)
          .validarPeriodo(atencion.idAnimal, e.fechaCaptura);
    }
  }

  @override
  Future<EvidenciaFotografica> crear(EvidenciaFotografica e) async {
    try {
      return await _bd.transaction(() async {
        await _validar(e);
        return _bd
            .into(_bd.evidenciasFotograficas)
            .insertReturning(
              EvidenciasFotograficasCompanion.insert(
                idEvidencia: const Uuid().v4(),
                idAnimal: Value(e.idAnimal),
                idAtencion: Value(e.idAtencion),
                fechaCaptura: e.fechaCaptura,
                descripcion: Value(e.descripcion),
                rutaLocal: Value(e.rutaLocal),
                referenciaRemota: Value(e.referenciaRemota),
                fechaActualizacion: DateTime.now().toUtc(),
              ),
            );
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la evidencia.',
      );
    }
  }

  @override
  Future<EvidenciaFotografica?> obtener(String id) async {
    try {
      return await (_bd.select(_bd.evidenciasFotograficas)..where(
            (e) => e.idEvidencia.equals(id) & e.fechaEliminacion.isNull(),
          ))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar la evidencia.',
      );
    }
  }

  @override
  Future<List<EvidenciaFotografica>> listar({
    String? idAnimal,
    String? idAtencion,
  }) async {
    if (idAnimal != null && idAtencion != null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Filtra por animal o atención, no por ambos.',
      );
    }
    try {
      final q = _bd.select(_bd.evidenciasFotograficas)
        ..where((e) => e.fechaEliminacion.isNull());
      if (idAnimal != null) {
        q.where((e) => e.idAnimal.equals(idAnimal));
      }
      if (idAtencion != null) {
        q.where((e) => e.idAtencion.equals(idAtencion));
      }
      q.orderBy([(e) => OrderingTerm.desc(e.fechaCaptura)]);
      return await q.get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudieron consultar las evidencias.',
      );
    }
  }

  @override
  Future<EvidenciaFotografica> actualizar(EvidenciaFotografica e) async {
    try {
      return await _bd.transaction(() async {
        await _validar(e);
        final cantidad =
            await (_bd.update(_bd.evidenciasFotograficas)..where(
                  (fila) =>
                      fila.idEvidencia.equals(e.idEvidencia) &
                      fila.fechaEliminacion.isNull(),
                ))
                .write(
                  EvidenciasFotograficasCompanion(
                    idAnimal: Value(e.idAnimal),
                    idAtencion: Value(e.idAtencion),
                    fechaCaptura: Value(e.fechaCaptura),
                    descripcion: Value(e.descripcion),
                    rutaLocal: Value(e.rutaLocal),
                    referenciaRemota: Value(e.referenciaRemota),
                    fechaActualizacion: Value(DateTime.now().toUtc()),
                    estadoSync: const Value('pendiente'),
                  ),
                );
        if (cantidad == 0) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La evidencia no existe.',
          );
        }
        return (await obtener(e.idEvidencia))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar la evidencia.',
      );
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      final ahora = DateTime.now().toUtc();
      final cantidad =
          await (_bd.update(_bd.evidenciasFotograficas)..where(
                (e) => e.idEvidencia.equals(id) & e.fechaEliminacion.isNull(),
              ))
              .write(
                EvidenciasFotograficasCompanion(
                  fechaEliminacion: Value(ahora),
                  fechaActualizacion: Value(ahora),
                  estadoSync: const Value('pendiente'),
                ),
              );
      if (cantidad == 0) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.referenciaInexistente,
          'La evidencia no existe.',
        );
      }
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo eliminar la evidencia.',
      );
    }
  }
}
