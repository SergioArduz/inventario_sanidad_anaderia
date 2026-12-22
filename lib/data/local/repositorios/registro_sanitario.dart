import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../database/base_de_datos.dart';
import 'repositorio_atenciones_drift.dart';
import 'repositorio_jornadas_drift.dart';

/// Registra la jornada y su atención en una sola transacción.
final class RegistroSanitario {
  RegistroSanitario(this.bd);
  final BaseDeDatos bd;

  Future<AtencionAnimal> registrar({
    required String idAnimal,
    required String idFinca,
    required String idResponsable,
    required String tipo,
    required DateTime fecha,
    DateTime? proxima,
    String? producto,
    String? observaciones,
  }) {
    if (!['vacuna', 'desparasitacion', 'enfermedad', 'tratamiento'].contains(tipo)) {
      throw const ErrorRepositorio(CodigoErrorRepositorio.datosInvalidos, 'Selecciona un tipo de atención válido.');
    }
    if (fecha.isAfter(DateTime.now()) || (proxima != null && proxima.isBefore(fecha))) {
      throw const ErrorRepositorio(CodigoErrorRepositorio.datosInvalidos, 'Revisa las fechas de la atención.');
    }
    return bd.transaction(() async {
      final jornada = await RepositorioJornadasDrift(bd).crear(JornadaSanitaria(
        idJornada: '', idFinca: idFinca, idUsuarioResponsable: idResponsable,
        tipoAtencion: tipo, fechaJornada: fecha, fechaActualizacion: DateTime.now().toUtc(),
      ));
      final repositorio = RepositorioAtencionesDrift(bd);
      final realizada = await repositorio.crear(AtencionAnimal(
        idAtencion: '', idJornada: jornada.idJornada, idAnimal: idAnimal,
        estadoAtencion: 'realizada', fechaRealizacion: fecha,
        fechaProximaIndicada: proxima, producto: producto,
        observaciones: observaciones, fechaActualizacion: DateTime.now().toUtc(),
      ));
      if (proxima != null) {
        await repositorio.crear(AtencionAnimal(
          idAtencion: '', idJornada: jornada.idJornada, idAnimal: idAnimal,
          estadoAtencion: 'pendiente', fechaProximaIndicada: proxima,
          producto: producto, observaciones: observaciones,
          fechaActualizacion: DateTime.now().toUtc(),
        ));
      }
      return realizada;
    });
  }
}
