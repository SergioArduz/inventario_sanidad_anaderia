import '../models/modelos_ganaderos.dart';

abstract interface class RepositorioEvidencias {
  Future<EvidenciaFotografica> crear(EvidenciaFotografica evidencia);
  Future<EvidenciaFotografica?> obtener(String id);
  Future<List<EvidenciaFotografica>> listar({
    String? idAnimal,
    String? idAtencion,
  });
  Future<EvidenciaFotografica> actualizar(EvidenciaFotografica evidencia);
  Future<void> eliminar(String id);
}
