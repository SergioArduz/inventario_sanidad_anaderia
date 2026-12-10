import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioUsuarios {
  Future<Usuario> crear(Usuario usuario);
  Future<Usuario?> obtener(String id);
  Future<List<Usuario>> listar();
  Future<Usuario> actualizar(Usuario usuario);
  Future<void> eliminar(String id);
}
