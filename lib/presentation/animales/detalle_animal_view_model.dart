import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/repositorios/repositorio_movimientos_drift.dart';
import '../../domain/repositorios/repositorio_movimientos.dart';
import '../active_recall/active_recall_providers.dart';
import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_view_model.dart';
import 'formulario_animal_view_model.dart';

final movimientosDetalleProvider = Provider<RepositorioMovimientos>(
  (ref) => RepositorioMovimientosDrift(ref.watch(baseDeDatosProvider)),
);
final detalleAnimalProvider =
    NotifierProvider<DetalleAnimalViewModel, DetalleAnimalState>(
      DetalleAnimalViewModel.new,
    );

const _sinCambioDetalle = Object();

class DetalleAnimalState {
  DetalleAnimalState({
    this.animal,
    this.cargando = false,
    this.error,
    Map<String, List<String>> historial = const {},
    List<OpcionFormulario> responsables = const [],
    this.responsable = '',
    this.tipo = '',
    this.nombreFinca = '',
    this.cargandoResponsables = false,
    this.confirmando = false,
    this.errorBaja,
    this.efectoBaja = 0,
  }) : historial = Map.unmodifiable(
         historial.map((k, v) => MapEntry(k, List<String>.unmodifiable(v))),
       ),
       responsables = List.unmodifiable(responsables);
  final AnimalPresentacion? animal;
  final bool cargando, cargandoResponsables, confirmando;
  final String? error, errorBaja;
  final Map<String, List<String>> historial;
  final List<OpcionFormulario> responsables;
  final String responsable, tipo, nombreFinca;
  final int efectoBaja;
  DetalleAnimalState copyWith({
    AnimalPresentacion? animal,
    bool? cargando,
    Object? error = _sinCambioDetalle,
    Map<String, List<String>>? historial,
    List<OpcionFormulario>? responsables,
    String? responsable,
    String? tipo,
    String? nombreFinca,
    bool? cargandoResponsables,
    bool? confirmando,
    String? errorBaja,
    int? efectoBaja,
  }) => DetalleAnimalState(
    animal: animal ?? this.animal,
    cargando: cargando ?? this.cargando,
    error: identical(error, _sinCambioDetalle) ? this.error : error as String?,
    historial: historial ?? this.historial,
    responsables: responsables ?? this.responsables,
    responsable: responsable ?? this.responsable,
    tipo: tipo ?? this.tipo,
    nombreFinca: nombreFinca ?? this.nombreFinca,
    cargandoResponsables: cargandoResponsables ?? this.cargandoResponsables,
    confirmando: confirmando ?? this.confirmando,
    errorBaja: errorBaja,
    efectoBaja: efectoBaja ?? this.efectoBaja,
  );
}

sealed class DetalleAnimalEvent {
  const DetalleAnimalEvent();
}

class AbrirDetalleAnimal extends DetalleAnimalEvent {
  const AbrirDetalleAnimal(this.animal);
  final AnimalPresentacion animal;
}

class SolicitarBajaDetalle extends DetalleAnimalEvent {
  const SolicitarBajaDetalle();
}

class CancelarBajaDetalle extends DetalleAnimalEvent {
  const CancelarBajaDetalle();
}

class CambiarResponsableBaja extends DetalleAnimalEvent {
  const CambiarResponsableBaja(this.id);
  final String id;
}

class CambiarTipoBaja extends DetalleAnimalEvent {
  const CambiarTipoBaja(this.tipo);
  final String tipo;
}

class ConfirmarBajaDetalle extends DetalleAnimalEvent {
  const ConfirmarBajaDetalle();
}

class ConsumirEfectoBaja extends DetalleAnimalEvent {
  const ConsumirEfectoBaja(this.id);
  final int id;
}

String _fecha(DateTime? f) => f == null
    ? 'Sin fecha'
    : '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year.toString().padLeft(4, '0')}';

class DetalleAnimalViewModel extends Notifier<DetalleAnimalState> {
  int _revision = 0, _efecto = 0, _revisionBaja = 0;
  @override
  DetalleAnimalState build() => DetalleAnimalState();
  Future<void> onEvent(DetalleAnimalEvent evento) async {
    switch (evento) {
      case AbrirDetalleAnimal(:final animal):
        final revision = ++_revision;
        state = DetalleAnimalState(animal: animal, cargando: true);
        try {
          final finca = await ref
              .read(fincasFormularioProvider)
              .obtener(animal.idFincaActual);
          final movimientos = await ref
              .read(movimientosDetalleProvider)
              .listar(idAnimal: animal.idAnimal);
          final atenciones = await ref
              .read(atencionesRecallProvider)
              .listarPorAnimal(animal.idAnimal);
          final jornadas = await ref.read(jornadasRecallProvider).listar();
          final eventos = await ref
              .read(eventosRecallProvider)
              .listar(idHembra: animal.idAnimal);
          final ordenos = await ref
              .read(ordenosRecallProvider)
              .listar(idAnimal: animal.idAnimal);
          if (!ref.mounted || revision != _revision) return;
          final tipos = {for (final j in jornadas) j.idJornada: j.tipoAtencion};
          state = state.copyWith(
            cargando: false,
            nombreFinca: finca?.nombre ?? 'No disponible',
            historial: {
              'Movimientos': [
                for (final m in movimientos)
                  '${_fecha(m.fechaMovimiento)} · ${m.tipoMovimiento == 'altaInicial' ? 'Ingreso inicial' : m.tipoMovimiento}',
              ],
              'Atenciones': [
                for (final a in atenciones)
                  '${_fecha(a.fechaRealizacion ?? a.fechaProximaIndicada)} · ${tipos[a.idJornada] ?? 'Atención'} · ${a.estadoAtencion}',
              ],
              'Partos': [
                for (final e in eventos)
                  if (e.tipoEvento.trim().toLowerCase() == 'parto')
                    '${_fecha(e.fechaEvento)} · Parto',
              ],
              'Ordeños': [
                for (final o in ordenos)
                  '${_fecha(o.fecha)} · ${o.turno} · ${o.litros} litros',
              ],
            },
          );
        } catch (_) {
          if (ref.mounted && revision == _revision) {
            state = state.copyWith(
              cargando: false,
              error: 'No se pudo cargar el historial. Inténtalo de nuevo.',
            );
          }
        }
      case SolicitarBajaDetalle():
        final animal = state.animal;
        if (animal == null || state.confirmando) return;
        final revisionBaja = ++_revisionBaja;
        await ref
            .read(animalesViewModelProvider.notifier)
            .onEvent(SolicitarEliminarAnimal(animal.idAnimal));
        if (!ref.mounted ||
            ref
                    .read(animalesViewModelProvider)
                    .animalPendienteDeEliminar
                    ?.idAnimal !=
                animal.idAnimal) {
          return;
        }
        final revision = _revision;
        state = state.copyWith(
          cargandoResponsables: true,
          responsables: [],
          responsable: '',
          tipo: '',
        );
        try {
          final usuarios = await ref.read(usuariosFormularioProvider).listar();
          if (!ref.mounted ||
              revision != _revision ||
              revisionBaja != _revisionBaja ||
              ref
                      .read(animalesViewModelProvider)
                      .animalPendienteDeEliminar
                      ?.idAnimal !=
                  animal.idAnimal) {
            return;
          }
          state = state.copyWith(
            cargandoResponsables: false,
            responsables: usuarios
                .where((u) => u.estado.trim().toLowerCase() == 'activo')
                .map(
                  (u) => OpcionFormulario(
                    u.idUsuario,
                    '${u.nombre} ${u.apellido}',
                  ),
                )
                .toList(),
          );
        } catch (_) {
          if (ref.mounted && revision == _revision) {
            state = state.copyWith(
              cargandoResponsables: false,
              errorBaja: 'No se pudieron cargar los responsables.',
            );
          }
        }
      case CancelarBajaDetalle():
        if (state.confirmando) return;
        _revisionBaja++;
        await ref
            .read(animalesViewModelProvider.notifier)
            .onEvent(const CancelarEliminacion());
        if (ref.mounted) {
          await ref
              .read(animalesViewModelProvider.notifier)
              .onEvent(const LimpiarError());
        }
        if (ref.mounted) state = state.copyWith(responsable: '', tipo: '');
      case CambiarResponsableBaja(:final id):
        if (!state.confirmando && state.responsables.any((u) => u.id == id)) {
          state = state.copyWith(responsable: id);
        }
      case CambiarTipoBaja(:final tipo):
        if (!state.confirmando && ['venta', 'muerte'].contains(tipo)) {
          state = state.copyWith(tipo: tipo);
        }
      case ConfirmarBajaDetalle():
        final animal = state.animal;
        if (animal == null || state.confirmando || state.cargandoResponsables) {
          return;
        }
        if (state.responsable.isEmpty || state.tipo.isEmpty) {
          state = state.copyWith(
            errorBaja: 'Elige el motivo y el responsable.',
          );
          return;
        }
        if (ref
                .read(animalesViewModelProvider)
                .animalPendienteDeEliminar
                ?.idAnimal !=
            animal.idAnimal) {
          state = state.copyWith(errorBaja: 'Solicita nuevamente la baja.');
          return;
        }
        final revision = _revision;
        state = state.copyWith(confirmando: true);
        await ref
            .read(animalesViewModelProvider.notifier)
            .onEvent(
              ConfirmarEliminarAnimal(
                animal.idAnimal,
                idUsuarioResponsable: state.responsable,
                tipoMovimiento: state.tipo,
                fechaMovimiento: DateTime.now(),
              ),
            );
        if (!ref.mounted || revision != _revision) return;
        final lista = ref.read(animalesViewModelProvider);
        if (lista.error != null || lista.animalPendienteDeEliminar != null) {
          state = state.copyWith(
            confirmando: false,
            errorBaja: lista.error ?? 'No se pudo registrar la baja.',
          );
        } else {
          state = state.copyWith(confirmando: false, efectoBaja: ++_efecto);
        }
      case ConsumirEfectoBaja(:final id):
        if (state.efectoBaja == id) state = state.copyWith(efectoBaja: 0);
    }
  }
}
