import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/repositorios/repositorio_movimientos_drift.dart';
import '../../domain/repositorios/repositorio_movimientos.dart';
import '../animales/animales_view_model.dart';
import 'active_recall_providers.dart';

final movimientosRecallProvider = Provider<RepositorioMovimientos>(
  (ref) => RepositorioMovimientosDrift(ref.watch(baseDeDatosProvider)),
);

enum FaseRecall { recordando, cargando, comparacion, evaluada, error }

enum ResultadoRecall { olvidado, bien, facil }

sealed class EventoRecall {
  const EventoRecall();
}

class ActualizarRecuerdo extends EventoRecall {
  const ActualizarRecuerdo(this.texto);
  final String texto;
}

class CompararJornada extends EventoRecall {
  const CompararJornada();
}

class EvaluarRecuerdo extends EventoRecall {
  const EvaluarRecuerdo(this.resultado);
  final ResultadoRecall resultado;
}

class ReiniciarRepaso extends EventoRecall {
  const ReiniciarRepaso();
}

class RegistroJornada {
  const RegistroJornada({required this.descripcion, required this.fecha});
  final String descripcion;
  final DateTime fecha;
}

class EstadoRecall {
  EstadoRecall({
    required this.fecha,
    this.fase = FaseRecall.recordando,
    this.recuerdo = '',
    List<RegistroJornada> movimientos = const [],
    List<RegistroJornada> atenciones = const [],
    List<RegistroJornada> ordenos = const [],
    this.resultado,
    this.error,
  }) : movimientos = List.unmodifiable(movimientos),
       atenciones = List.unmodifiable(atenciones),
       ordenos = List.unmodifiable(ordenos);
  final DateTime fecha;
  final FaseRecall fase;
  final String recuerdo;
  final List<RegistroJornada> movimientos, atenciones, ordenos;
  final ResultadoRecall? resultado;
  final String? error;
  EstadoRecall copyWith({
    DateTime? fecha,
    FaseRecall? fase,
    String? recuerdo,
    List<RegistroJornada>? movimientos,
    List<RegistroJornada>? atenciones,
    List<RegistroJornada>? ordenos,
    ResultadoRecall? resultado,
    String? error,
  }) => EstadoRecall(
    fecha: fecha ?? this.fecha,
    fase: fase ?? this.fase,
    recuerdo: recuerdo ?? this.recuerdo,
    movimientos: movimientos ?? this.movimientos,
    atenciones: atenciones ?? this.atenciones,
    ordenos: ordenos ?? this.ordenos,
    resultado: resultado ?? this.resultado,
    error: error,
  );
}

final activeRecallProvider =
    NotifierProvider<ActiveRecallViewModel, EstadoRecall>(
      ActiveRecallViewModel.new,
    );

class ActiveRecallViewModel extends Notifier<EstadoRecall> {
  int _revision = 0;
  @override
  EstadoRecall build() =>
      EstadoRecall(fecha: ref.read(relojRecallProvider)().toLocal());

  Future<void> onEvent(EventoRecall evento) async {
    switch (evento) {
      case ActualizarRecuerdo(:final texto):
        if (state.fase == FaseRecall.recordando ||
            state.fase == FaseRecall.error) {
          state = state.copyWith(recuerdo: texto, fase: FaseRecall.recordando);
        }
      case CompararJornada():
        if ((state.fase != FaseRecall.recordando &&
                state.fase != FaseRecall.error) ||
            state.recuerdo.trim().isEmpty) {
          return;
        }
        final revision = ++_revision;
        final fecha = state.fecha.toLocal();
        final inicio = DateTime(fecha.year, fecha.month, fecha.day);
        final siguiente = DateTime(fecha.year, fecha.month, fecha.day + 1);
        final hasta = siguiente.subtract(const Duration(microseconds: 1));
        state = state.copyWith(fase: FaseRecall.cargando);
        try {
          final animales = await ref.read(repositorioAnimalesProvider).listar();
          final movimientos = await ref
              .read(movimientosRecallProvider)
              .listar();
          final jornadas = await ref.read(jornadasRecallProvider).listar();
          final ordenos = await ref
              .read(ordenosRecallProvider)
              .listar(desde: inicio, hasta: hasta);
          final nombres = {
            for (final a in animales)
              a.idAnimal: a.nombre?.trim().isNotEmpty == true
                  ? '${a.nombre!.trim()} (${a.codigoInterno})'
                  : a.codigoInterno,
          };
          final tipos = {for (final j in jornadas) j.idJornada: j.tipoAtencion};
          String nombre(String id) => nombres[id] ?? 'Animal no disponible';
          bool esDelDia(DateTime fecha) =>
              !fecha.isBefore(inicio) && fecha.isBefore(siguiente);
          final atenciones = <RegistroJornada>[];
          for (final animal in animales) {
            final realizadas = await ref
                .read(atencionesRecallProvider)
                .listarRealizadas(
                  idAnimal: animal.idAnimal,
                  desde: inicio,
                  hasta: hasta,
                );
            for (final a in realizadas) {
              final fecha = a.fechaRealizacion;
              if (fecha != null && esDelDia(fecha)) {
                atenciones.add(
                  RegistroJornada(
                    fecha: fecha,
                    descripcion:
                        '${nombre(a.idAnimal)} · ${tipos[a.idJornada] ?? 'Atención sanitaria'} · ${a.estadoAtencion}',
                  ),
                );
              }
            }
          }
          if (!ref.mounted || revision != _revision) return;
          final movimientosDelDia = [
            for (final m in movimientos)
              if (esDelDia(m.fechaMovimiento))
                RegistroJornada(
                  fecha: m.fechaMovimiento,
                  descripcion:
                      '${nombre(m.idAnimal)} · ${m.tipoMovimiento == 'altaInicial' ? 'Ingreso inicial' : m.tipoMovimiento}',
                ),
          ];
          final ordenosDelDia = [
            for (final o in ordenos)
              if (esDelDia(o.fecha))
                RegistroJornada(
                  fecha: o.fecha,
                  descripcion:
                      '${nombre(o.idVaca)} · ${o.turno} · ${o.litros} litros',
                ),
          ];
          for (final lista in [movimientosDelDia, atenciones, ordenosDelDia]) {
            lista.sort((a, b) => a.fecha.compareTo(b.fecha));
          }
          state = state.copyWith(
            fase: FaseRecall.comparacion,
            movimientos: movimientosDelDia,
            atenciones: atenciones,
            ordenos: ordenosDelDia,
          );
        } catch (_) {
          if (ref.mounted && revision == _revision) {
            state = state.copyWith(
              fase: FaseRecall.error,
              error: 'No se pudieron cargar los registros. Inténtalo de nuevo.',
            );
          }
        }
      case EvaluarRecuerdo(:final resultado):
        if (state.fase == FaseRecall.comparacion) {
          state = state.copyWith(
            fase: FaseRecall.evaluada,
            resultado: resultado,
          );
        }
      case ReiniciarRepaso():
        _revision++;
        state = EstadoRecall(fecha: ref.read(relojRecallProvider)().toLocal());
    }
  }
}
