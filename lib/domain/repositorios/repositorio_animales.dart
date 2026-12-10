import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioAnimales {
  /// Incorpora al inventario digital un animal que ya estaba en la finca.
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
  });
}
