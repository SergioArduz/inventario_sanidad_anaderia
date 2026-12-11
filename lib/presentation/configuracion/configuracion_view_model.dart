import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/modelos_ganaderos.dart';
import '../animales/formulario_animal_view_model.dart';

final configuracionProvider =
    NotifierProvider<ConfiguracionViewModel, ConfiguracionState>(
      ConfiguracionViewModel.new,
    );

class ConfiguracionState {
  ConfiguracionState({
    Map<String, String> campos = const {},
    Map<String, String> errores = const {},
    this.guardando = false,
    this.mensaje,
    this.error,
    this.revisionFinca = 0,
    this.revisionUsuario = 0,
  }) : campos = Map.unmodifiable(campos),
       errores = Map.unmodifiable(errores);
  final Map<String, String> campos, errores;
  final bool guardando;
  final String? mensaje, error;
  final int revisionFinca, revisionUsuario;
  ConfiguracionState copyWith({
    Map<String, String>? campos,
    Map<String, String>? errores,
    bool? guardando,
    String? mensaje,
    String? error,
    int? revisionFinca,
    int? revisionUsuario,
  }) => ConfiguracionState(
    campos: campos ?? this.campos,
    errores: errores ?? this.errores,
    guardando: guardando ?? this.guardando,
    mensaje: mensaje,
    error: error,
    revisionFinca: revisionFinca ?? this.revisionFinca,
    revisionUsuario: revisionUsuario ?? this.revisionUsuario,
  );
}

sealed class ConfiguracionEvent {
  const ConfiguracionEvent();
}

class CambiarDatoConfiguracion extends ConfiguracionEvent {
  const CambiarDatoConfiguracion(this.campo, this.valor);
  final String campo, valor;
}

class GuardarFinca extends ConfiguracionEvent {
  const GuardarFinca();
}

class GuardarResponsable extends ConfiguracionEvent {
  const GuardarResponsable();
}

class ConfiguracionViewModel extends Notifier<ConfiguracionState> {
  @override
  ConfiguracionState build() => ConfiguracionState();
  Future<void> onEvent(ConfiguracionEvent evento) async {
    if (state.guardando) return;
    switch (evento) {
      case CambiarDatoConfiguracion(:final campo, :final valor):
        final errores = {...state.errores}..remove(campo);
        state = state.copyWith(
          campos: {...state.campos, campo: valor},
          errores: errores,
        );
      case GuardarFinca():
      case GuardarResponsable():
        final esFinca = evento is GuardarFinca;
        final obligatorios = esFinca
            ? ['finca', 'municipio']
            : ['nombre', 'apellido'];
        final errores = {
          for (final c in obligatorios)
            if ((state.campos[c] ?? '').trim().isEmpty)
              c: 'Este campo es obligatorio.',
        };
        if (errores.isNotEmpty) {
          state = state.copyWith(errores: errores);
          return;
        }
        final c = state.campos;
        state = state.copyWith(guardando: true, errores: {});
        try {
          if (esFinca) {
            await ref
                .read(fincasFormularioProvider)
                .crear(
                  Finca(
                    idFinca: '',
                    nombre: c['finca']!.trim(),
                    municipio: c['municipio']!.trim(),
                    fechaActualizacion: DateTime.now(),
                  ),
                );
          } else {
            await ref
                .read(usuariosFormularioProvider)
                .crear(
                  Usuario(
                    idUsuario: '',
                    nombre: c['nombre']!.trim(),
                    apellido: c['apellido']!.trim(),
                    estado: 'activo',
                    rolGeneral: 'productor',
                    fechaActualizacion: DateTime.now(),
                  ),
                );
          }
          if (!ref.mounted) return;
          final campos = {...state.campos};
          for (final campo in obligatorios) {
            campos.remove(campo);
          }
          state = state.copyWith(
            guardando: false,
            campos: campos,
            mensaje: esFinca ? 'Finca guardada.' : 'Responsable guardado.',
            revisionFinca: state.revisionFinca + (esFinca ? 1 : 0),
            revisionUsuario: state.revisionUsuario + (esFinca ? 0 : 1),
          );
        } catch (_) {
          if (ref.mounted) {
            state = state.copyWith(
              guardando: false,
              error: 'No se pudo guardar. Inténtalo de nuevo.',
            );
          }
        }
    }
  }
}
