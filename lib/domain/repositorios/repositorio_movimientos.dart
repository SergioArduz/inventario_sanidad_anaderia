import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioMovimientos {
  Future<MovimientoInventario> trasladar({
    required String idAnimal,
    required String idFincaDestino,
    required String idUsuarioResponsable,
    required DateTime fechaMovimiento,
    String? observaciones,
  });
  Future<MovimientoInventario?> obtener(String id);
  Future<List<MovimientoInventario>> listar({String? idAnimal});

  /// Devuelve los movimientos vigentes con el mismo instante para un animal.
  Future<List<MovimientoInventario>> detectarFechasEmpatadas({
    String? idAnimal,
  });
  Future<MovimientoInventario> actualizarObservaciones(
    String id,
    String? observaciones,
  );

  /// Corrige un movimiento siempre que la secuencia resultante sea coherente.
  Future<MovimientoInventario> corregir(MovimientoInventario movimiento);

  /// Aplica correcciones coordinadas a varios movimientos del mismo animal.
  Future<List<MovimientoInventario>> corregirConjunto(
    List<MovimientoInventario> movimientos, {
    List<JornadaSanitaria> jornadas = const [],
    List<AtencionAnimal> atenciones = const [],
    List<EventoReproductivo> eventos = const [],
    List<Ordeno> ordenos = const [],
  });

  /// Anula un movimiento y corrige sus consecuencias en la misma transacción.
  Future<void> eliminar(
    String id, {
    List<MovimientoInventario> movimientos = const [],
    List<JornadaSanitaria> jornadas = const [],
    List<AtencionAnimal> atenciones = const [],
    List<EventoReproductivo> eventos = const [],
    List<Ordeno> ordenos = const [],
  });
}
