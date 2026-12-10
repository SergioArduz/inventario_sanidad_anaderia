import 'package:drift/drift.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_atenciones.dart';
import '../database/base_de_datos.dart';

final class RepositorioAtencionesDrift implements RepositorioAtenciones {
  RepositorioAtencionesDrift(this._bd);

  final BaseDeDatos _bd;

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
