import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioFincas {
  Future<Finca> crear(Finca finca);
  Future<Finca?> obtener(String id);
  Future<List<Finca>> listar();
  Future<Finca> actualizar(Finca finca);
  Future<void> eliminar(String id);
}
