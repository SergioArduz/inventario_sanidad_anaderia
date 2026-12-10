import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioAsignaciones {
  Future<AsignacionFinca> crear(AsignacionFinca asignacion);
  Future<AsignacionFinca?> obtener(String id);
  Future<List<AsignacionFinca>> listar({String? idFinca, String? idUsuario});
  Future<AsignacionFinca> actualizar(AsignacionFinca asignacion);
  Future<void> eliminar(String id);
}
