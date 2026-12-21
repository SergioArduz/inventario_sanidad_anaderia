import 'package:drift/drift.dart';

import '../local/database/base_de_datos.dart';
import '../local/repositorios/validacion_historial.dart';

/// Valida el estado propuesto dentro de la misma transacción que aplica un lote.
/// Lanza una excepción si algún historial o actividad quedaría incompatible.
Future<void> validarLoteRelacional(BaseDeDatos bd) async {
  final historial = ValidacionHistorial(bd);
  final animales = await (bd.select(bd.animales)
        ..where((a) => a.fechaEliminacion.isNull()))
      .get();
  for (final animal in animales) {
    final movimientos = await historial.historial(animal.idAnimal);
    final fincaFinal = ValidacionHistorial.validarSecuencia(movimientos);
    if (animal.idFincaActual != fincaFinal) {
      throw StateError('La finca actual contradice el historial del animal.');
    }
    if (animal.fechaNacimiento != null &&
        movimientos.any((m) => m.fechaMovimiento.isBefore(animal.fechaNacimiento!))) {
      throw StateError('Un movimiento es anterior al nacimiento.');
    }
    final ingreso = movimientos.first;
    if (ingreso.tipoMovimiento == 'nacimiento') {
      final idParto = animal.idPartoOrigen;
      if (idParto == null || animal.fechaNacimiento == null) {
        throw StateError('El nacimiento no tiene parto o fecha de nacimiento.');
      }
      final parto = await (bd.select(bd.eventosReproductivos)
            ..where((e) => e.idEvento.equals(idParto) & e.fechaEliminacion.isNull()))
          .getSingleOrNull();
      final fecha = animal.fechaNacimiento!;
      if (parto == null ||
          parto.tipoEvento.trim().toLowerCase() != 'parto' ||
          parto.idHembra == animal.idAnimal ||
          parto.idFinca != ingreso.idFincaDestino ||
          parto.fechaEvento.year != fecha.year ||
          parto.fechaEvento.month != fecha.month ||
          parto.fechaEvento.day != fecha.day) {
        throw StateError('El parto no coincide con el nacimiento.');
      }
    } else if (animal.idPartoOrigen != null) {
      throw StateError('El parto de origen requiere un ingreso por nacimiento.');
    }
    await historial.validarActividades(animal.idAnimal, secuencia: movimientos);
  }
}
