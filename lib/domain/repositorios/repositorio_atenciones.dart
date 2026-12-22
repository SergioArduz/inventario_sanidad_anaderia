import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioAtenciones {
  Future<AtencionAnimal> crear(AtencionAnimal atencion);
  Future<AtencionAnimal> actualizar(AtencionAnimal atencion);
  Future<AtencionAnimal?> obtener(String idAtencion);
  Future<void> eliminar(String idAtencion);
  Future<List<AtencionAnimal>> listarPorAnimal(String idAnimal);

  /// Filtra por fecha de realización. Los límites son instantes inclusivos.
  Future<List<AtencionAnimal>> listarRealizadas({
    required String idAnimal,
    DateTime? desde,
    DateTime? hasta,
  });

  /// Filtra por próxima fecha indicada. Sin límites, incluye las pendientes
  /// que todavía no tienen fecha.
  Future<List<AtencionAnimal>> listarPendientes({
    required String idAnimal,
    DateTime? desde,
    DateTime? hasta,
  });
}
