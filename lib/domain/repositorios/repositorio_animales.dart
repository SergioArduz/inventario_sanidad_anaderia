import '../models/modelos_ganaderos.dart';

enum TipoIngresoAnimal { altaInicial, compra, nacimiento }

abstract interface class RepositorioAnimales {
  Future<List<Animal>> listar({String? busqueda, bool soloActivos = false});
  Stream<List<Animal>> observar({String? busqueda, bool soloActivos = false});
  Future<Animal?> obtener(String idAnimal);
  Future<Animal> actualizar(Animal animal);
  Future<void> registrarBaja({
    required String idAnimal,
    required String idUsuarioResponsable,
    required String tipoMovimiento,
    required DateTime fechaMovimiento,
    String? observaciones,
  });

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

  Future<Animal> registrarIngreso({
    required TipoIngresoAnimal tipo,
    required DateTime fechaIngreso,
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
    String? idPartoOrigen,
    String? observaciones,
  });
}
