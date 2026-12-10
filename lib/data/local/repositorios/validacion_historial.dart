import 'dart:async';

import 'package:drift/drift.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../database/base_de_datos.dart';

/// Regla común para escrituras y correcciones dentro de una transacción.
final class ValidacionHistorial {
  ValidacionHistorial(this.bd);
  final BaseDeDatos bd;
  static final Object _diferir = Object();

  static Future<T> diferirDuranteCorreccion<T>(Future<T> Function() accion) =>
      runZoned(accion, zoneValues: {_diferir: true});

  static String validarSecuencia(List<MovimientoInventario> movimientos) {
    movimientos.sort((a, b) => a.fechaMovimiento.compareTo(b.fechaMovimiento));
    if (movimientos.isEmpty ||
        ![
          'altaInicial',
          'compra',
          'nacimiento',
        ].contains(movimientos.first.tipoMovimiento) ||
        movimientos.first.idFincaOrigen != null ||
        movimientos.first.idFincaDestino == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'El historial debe comenzar con un ingreso válido.',
      );
    }
    var finca = movimientos.first.idFincaDestino!;
    var activo = true;
    for (var i = 1; i < movimientos.length; i++) {
      final actual = movimientos[i];
      if (!actual.fechaMovimiento.isAfter(movimientos[i - 1].fechaMovimiento) ||
          !activo ||
          actual.idFincaOrigen != finca) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'El historial tiene fechas empatadas, orden o fincas inconsistentes.',
        );
      }
      if (actual.tipoMovimiento == 'traslado' &&
          actual.idFincaDestino != null &&
          actual.idFincaDestino != finca) {
        finca = actual.idFincaDestino!;
      } else if (['venta', 'muerte'].contains(actual.tipoMovimiento) &&
          actual.idFincaDestino == null) {
        activo = false;
      } else {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'El tipo de movimiento contradice el historial.',
        );
      }
    }
    return finca;
  }

  static String fincaEn(
    List<MovimientoInventario> movimientos,
    DateTime fecha,
  ) {
    validarSecuencia(movimientos);
    String? finca;
    for (final m in movimientos) {
      if (m.fechaMovimiento.isAfter(fecha)) break;
      if ([
        'altaInicial',
        'compra',
        'nacimiento',
        'traslado',
      ].contains(m.tipoMovimiento)) {
        finca = m.idFincaDestino;
      } else {
        finca = null;
      }
    }
    if (finca == null) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La actividad está fuera del período activo del animal.',
      );
    }
    return finca;
  }

  Future<List<MovimientoInventario>> historial(String idAnimal) async =>
      (bd.select(bd.movimientosInventario)..where(
            (m) => m.idAnimal.equals(idAnimal) & m.fechaEliminacion.isNull(),
          ))
          .get();

  Future<void> validarUbicacion(
    String idAnimal,
    String idFinca,
    DateTime fecha,
  ) async {
    if (Zone.current[_diferir] == true) return;
    final movimientos = await historial(idAnimal);
    if (fincaEn(movimientos, fecha) != idFinca) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La finca no coincide con el historial del animal en la fecha indicada.',
      );
    }
  }

  /// Las evidencias no guardan finca, pero requieren un animal activo.
  Future<void> validarPeriodo(String idAnimal, DateTime fecha) async {
    if (Zone.current[_diferir] == true) return;
    fincaEn(await historial(idAnimal), fecha);
  }

  Future<void> validarActividades(
    String idAnimal, {
    List<MovimientoInventario>? secuencia,
  }) async {
    final movimientos = secuencia ?? await historial(idAnimal);
    validarSecuencia(movimientos);
    final ordenos =
        await (bd.select(bd.ordenos)..where(
              (o) => o.idVaca.equals(idAnimal) & o.fechaEliminacion.isNull(),
            ))
            .get();
    final eventos =
        await (bd.select(bd.eventosReproductivos)..where(
              (e) => e.idHembra.equals(idAnimal) & e.fechaEliminacion.isNull(),
            ))
            .get();
    final atenciones =
        await (bd.select(bd.atencionesAnimal)..where(
              (a) => a.idAnimal.equals(idAnimal) & a.fechaEliminacion.isNull(),
            ))
            .get();
    for (final o in ordenos) {
      if (fincaEn(movimientos, o.fecha) != o.idFinca) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'Un ordeño contradice el historial.',
        );
      }
    }
    for (final e in eventos) {
      if (fincaEn(movimientos, e.fechaEvento) != e.idFinca) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'Un evento contradice el historial.',
        );
      }
    }
    for (final a in atenciones) {
      final j =
          await (bd.select(bd.jornadasSanitarias)..where(
                (j) =>
                    j.idJornada.equals(a.idJornada) &
                    j.fechaEliminacion.isNull(),
              ))
              .getSingleOrNull();
      if (j == null ||
          fincaEn(movimientos, a.fechaRealizacion ?? j.fechaJornada) !=
              j.idFinca) {
        throw const ErrorRepositorio(
          CodigoErrorRepositorio.datosInvalidos,
          'Una atención contradice el historial.',
        );
      }
    }
    final evidencias =
        await (bd.select(bd.evidenciasFotograficas)..where(
              (e) =>
                  e.fechaEliminacion.isNull() &
                  (e.idAnimal.equals(idAnimal) |
                      e.idAtencion.isIn(atenciones.map((a) => a.idAtencion))),
            ))
            .get();
    for (final evidencia in evidencias) {
      fincaEn(movimientos, evidencia.fechaCaptura);
    }
  }
}
