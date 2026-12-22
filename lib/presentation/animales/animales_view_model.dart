import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database/base_de_datos.dart';
import '../../data/recordatorios/recordatorios_sanitarios.dart';
import '../../data/local/repositorios/repositorio_animales_drift.dart';
import '../../domain/models/modelos_ganaderos.dart';
import '../../domain/repositorios/error_repositorio.dart';
import '../../domain/repositorios/repositorio_animales.dart';
import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_state.dart';

final baseDeDatosProvider = Provider<BaseDeDatos>((ref) {
  final base = BaseDeDatos.local();
  ref.onDispose(() => unawaited(base.close()));
  return base;
});

final recordatoriosSanitariosProvider = Provider<RecordatoriosSanitarios>((
  ref,
) {
  final servicio = RecordatoriosSanitarios(ref.watch(baseDeDatosProvider));
  ref.onDispose(() => unawaited(servicio.dispose()));
  return servicio;
});

final repositorioAnimalesProvider = Provider<RepositorioAnimales>(
  (ref) => RepositorioAnimalesDrift(ref.watch(baseDeDatosProvider)),
);

final animalesViewModelProvider =
    NotifierProvider<AnimalesViewModel, AnimalesState>(AnimalesViewModel.new);

/// Único punto de entrada de las intenciones de la vista.
final class AnimalesViewModel extends Notifier<AnimalesState> {
  StreamSubscription<List<Animal>>? _suscripcion;
  int _generacion = 0;
  bool _operando = false;
  bool _esperandoLista = false;
  Completer<void>? _primeraLista;

  void _terminarEspera() {
    final espera = _primeraLista;
    if (espera != null && !espera.isCompleted) espera.complete();
  }

  @override
  AnimalesState build() {
    ref.onDispose(() {
      _generacion++;
      _terminarEspera();
      unawaited(_suscripcion?.cancel());
    });
    return AnimalesState();
  }

  Future<void> onEvent(AnimalesEvent evento) async {
    if (_operando &&
        (evento is AgregarAnimal ||
            evento is EditarAnimal ||
            evento is SolicitarEliminarAnimal ||
            evento is ConfirmarEliminarAnimal ||
            evento is CancelarEliminacion)) {
      state = state.copyWith(
        error: 'Hay una operación en curso. Inténtalo de nuevo.',
      );
      return;
    }
    switch (evento) {
      case CambiarCampoAnimal(:final campo, :final valor):
        final formulario = state.formulario;
        state = state.copyWith(
          formulario: switch (campo) {
            CampoFormularioAnimal.idFinca => formulario.copyWith(
              idFinca: valor,
            ),
            CampoFormularioAnimal.idUsuarioResponsable => formulario.copyWith(
              idUsuarioResponsable: valor,
            ),
            CampoFormularioAnimal.codigoInterno => formulario.copyWith(
              codigoInterno: valor,
            ),
            CampoFormularioAnimal.nombre => formulario.copyWith(nombre: valor),
            CampoFormularioAnimal.arete => formulario.copyWith(arete: valor),
            CampoFormularioAnimal.sexo => formulario.copyWith(sexo: valor),
            CampoFormularioAnimal.categoria => formulario.copyWith(
              categoria: valor,
            ),
            CampoFormularioAnimal.precisionFechaNacimiento =>
              formulario.copyWith(precisionFechaNacimiento: valor),
          },
        );
      case CargarAnimales():
        await _observar(state.busqueda);
      case BuscarAnimales(:final texto):
        await _observar(texto);
      case AgregarAnimal(:final datos):
        await _ejecutar(() async {
          final ficha = datos.datos;
          _validarDatos(ficha);
          await ref
              .read(repositorioAnimalesProvider)
              .registrarIngreso(
                tipo: datos.tipo,
                fechaIngreso: datos.fechaIngreso,
                idFinca: datos.idFinca,
                idUsuarioResponsable: datos.idUsuarioResponsable,
                codigoInterno: ficha.codigoInterno,
                sexo: ficha.sexo,
                categoria: ficha.categoria,
                precisionFechaNacimiento: ficha.precisionFechaNacimiento,
                nombre: ficha.nombre,
                arete: ficha.arete,
                fechaNacimiento: ficha.fechaNacimiento,
                idPartoOrigen: ficha.idPartoOrigen,
                observaciones: datos.observaciones,
              );
        });
      case EditarAnimal(:final idAnimal, :final datos):
        await _ejecutar(() async {
          _validarDatos(datos);
          final repositorio = ref.read(repositorioAnimalesProvider);
          final animal = await repositorio.obtener(idAnimal);
          if (animal == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.referenciaInexistente,
              'El animal no existe o fue eliminado.',
            );
          }
          // El modelo mutable es una copia privada, nunca se expone al estado.
          final editado = Animal(
            idAnimal: animal.idAnimal,
            idFincaActual: animal.idFincaActual,
            idPartoOrigen: datos.idPartoOrigen,
            codigoInterno: datos.codigoInterno,
            nombre: datos.nombre,
            arete: datos.arete,
            sexo: datos.sexo,
            categoria: datos.categoria,
            fechaNacimiento: datos.fechaNacimiento,
            precisionFechaNacimiento: datos.precisionFechaNacimiento,
            fechaActualizacion: animal.fechaActualizacion,
            estadoSync: animal.estadoSync,
            versionServidor: animal.versionServidor,
            fechaEliminacion: animal.fechaEliminacion,
          );
          await repositorio.actualizar(editado);
        });
      case SolicitarEliminarAnimal(:final idAnimal):
        final coincidencias = state.animales.where(
          (a) => a.idAnimal == idAnimal,
        );
        if (coincidencias.isEmpty) {
          state = state.copyWith(
            error: 'El animal no está disponible en la lista.',
          );
        } else {
          state = state.copyWith(
            animalPendienteDeEliminar: coincidencias.first,
            error: null,
          );
        }
      case ConfirmarEliminarAnimal():
        if (state.animalPendienteDeEliminar?.idAnimal != evento.idAnimal) {
          state = state.copyWith(error: 'Solicita primero la baja del animal.');
          return;
        }
        await _ejecutar(() async {
          if (state.animalPendienteDeEliminar?.idAnimal != evento.idAnimal) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'La confirmación de baja ya no está vigente. Solicítala de nuevo.',
            );
          }
          if (evento.idUsuarioResponsable.trim().isEmpty ||
              !['venta', 'muerte'].contains(evento.tipoMovimiento) ||
              evento.fechaMovimiento.isAfter(DateTime.now())) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'Indica una venta o muerte, responsable y fecha válida.',
            );
          }
          await ref
              .read(repositorioAnimalesProvider)
              .registrarBaja(
                idAnimal: evento.idAnimal,
                idUsuarioResponsable: evento.idUsuarioResponsable,
                tipoMovimiento: evento.tipoMovimiento,
                fechaMovimiento: evento.fechaMovimiento,
                observaciones: evento.observaciones,
              );
          if (ref.mounted) {
            state = state.copyWith(animalPendienteDeEliminar: null);
          }
        });
      case CancelarEliminacion():
        state = state.copyWith(animalPendienteDeEliminar: null);
      case SeleccionarAnimal(:final idAnimal):
        final coincidencias = state.animales.where(
          (a) => a.idAnimal == idAnimal,
        );
        if (coincidencias.isEmpty) {
          state = state.copyWith(
            error: 'El animal no está disponible en la lista.',
          );
        } else {
          final animal = coincidencias.first;
          state = state.copyWith(
            animalSeleccionado: animal,
            formulario: state.formulario.copyWith(
              idFinca: animal.idFincaActual,
              codigoInterno: animal.codigoInterno,
              nombre: animal.nombre ?? '',
              arete: animal.arete ?? '',
              sexo: animal.sexo,
              categoria: animal.categoria,
              precisionFechaNacimiento: animal.precisionFechaNacimiento,
            ),
            revisionFormulario: state.revisionFormulario + 1,
            error: null,
          );
        }
      case LimpiarError():
        state = state.copyWith(error: null);
    }
  }

  Future<void> _observar(String busqueda) async {
    final generacion = ++_generacion;
    _terminarEspera();
    final espera = Completer<void>();
    _primeraLista = espera;
    _esperandoLista = true;
    state = state.copyWith(
      cargando: true,
      error: null,
      busqueda: busqueda,
      animales: busqueda == state.busqueda ? state.animales : const [],
      animalSeleccionado: busqueda == state.busqueda
          ? state.animalSeleccionado
          : null,
      animalPendienteDeEliminar: busqueda == state.busqueda
          ? state.animalPendienteDeEliminar
          : null,
      observacionActiva: false,
    );
    final anterior = _suscripcion;
    _suscripcion = null;
    await anterior?.cancel();
    if (!ref.mounted || generacion != _generacion) return;
    try {
      _suscripcion = ref
          .read(repositorioAnimalesProvider)
          .observar(busqueda: busqueda, soloActivos: true)
          .listen(
            (animales) {
              if (!ref.mounted || generacion != _generacion) return;
              _esperandoLista = false;
              final lista = animales
                  .map(AnimalPresentacion.desdeAnimal)
                  .toList();
              AnimalPresentacion? actual(AnimalPresentacion? previo) {
                if (previo == null) return null;
                return lista
                    .where((a) => a.idAnimal == previo.idAnimal)
                    .firstOrNull;
              }

              state = state.copyWith(
                animales: lista,
                cargando: _operando,
                observacionActiva: true,
                animalSeleccionado: actual(state.animalSeleccionado),
                animalPendienteDeEliminar: actual(
                  state.animalPendienteDeEliminar,
                ),
              );
              if (!espera.isCompleted) espera.complete();
            },
            onError: (Object error, StackTrace _) {
              if (!ref.mounted || generacion != _generacion) return;
              _generacion++;
              unawaited(_suscripcion?.cancel());
              _suscripcion = null;
              _esperandoLista = false;
              state = state.copyWith(
                cargando: _operando,
                error: _mensaje(error),
                observacionActiva: false,
              );
              if (!espera.isCompleted) espera.complete();
            },
            onDone: () {
              if (!ref.mounted || generacion != _generacion) {
                return;
              }
              _suscripcion = null;
              _esperandoLista = false;
              state = state.copyWith(
                cargando: _operando,
                error: 'No se pudo consultar el inventario.',
                observacionActiva: false,
              );
              if (!espera.isCompleted) espera.complete();
            },
          );
    } catch (error) {
      if (!ref.mounted || generacion != _generacion) return;
      _esperandoLista = false;
      _suscripcion = null;
      state = state.copyWith(
        cargando: _operando,
        error: _mensaje(error),
        observacionActiva: false,
      );
      if (!espera.isCompleted) espera.complete();
    }
    await espera.future;
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    _operando = true;
    state = state.copyWith(cargando: true, error: null);
    try {
      if (_suscripcion == null && !_esperandoLista) {
        await _observar(state.busqueda);
      }
      while (ref.mounted && _esperandoLista) {
        final espera = _primeraLista;
        if (espera == null) break;
        await espera.future;
      }
      if (!ref.mounted) return;
      if (!state.observacionActiva) return;
      await accion();
    } catch (error) {
      if (ref.mounted) state = state.copyWith(error: _mensaje(error));
    } finally {
      _operando = false;
      if (ref.mounted) state = state.copyWith(cargando: _esperandoLista);
    }
  }

  String _mensaje(Object error) => error is ErrorRepositorio
      ? error.mensaje
      : 'No se pudo completar la operación. Inténtalo de nuevo.';

  void _validarDatos(DatosAnimal datos) {
    if ([
          datos.codigoInterno,
          datos.sexo,
          datos.categoria,
          datos.precisionFechaNacimiento,
        ].any((valor) => valor.trim().isEmpty) ||
        (datos.fechaNacimiento?.isAfter(DateTime.now()) ?? false)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa los datos obligatorios y la fecha de nacimiento.',
      );
    }
  }
}
