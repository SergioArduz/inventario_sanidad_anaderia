import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioOrdenos {
  Future<Ordeno> crear(Ordeno ordeno);
  Future<Ordeno?> obtener(String id);
  Future<List<Ordeno>> listar({
    String? idAnimal,
    DateTime? desde,
    DateTime? hasta,
  });
  Future<Ordeno> actualizar(Ordeno ordeno);
  Future<void> eliminar(String id);
}
