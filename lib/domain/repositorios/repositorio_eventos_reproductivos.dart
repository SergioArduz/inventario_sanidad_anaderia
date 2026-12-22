import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioEventosReproductivos {
  Future<EventoReproductivo> crear(EventoReproductivo evento);
  Future<EventoReproductivo?> obtener(String id);
  Future<List<EventoReproductivo>> listar({String? idHembra});
  Future<EventoReproductivo> actualizar(EventoReproductivo evento);
  Future<void> eliminar(String id);
}
