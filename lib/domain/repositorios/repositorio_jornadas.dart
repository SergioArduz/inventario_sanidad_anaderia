import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioJornadas {
  Future<JornadaSanitaria> crear(JornadaSanitaria jornada);
  Future<JornadaSanitaria?> obtener(String id);
  Future<List<JornadaSanitaria>> listar({String? idFinca});
  Future<JornadaSanitaria> actualizar(JornadaSanitaria jornada);
  Future<void> eliminar(String id);
}
