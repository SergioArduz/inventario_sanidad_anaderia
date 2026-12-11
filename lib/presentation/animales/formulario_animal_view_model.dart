import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/repositorios/repositorio_fincas_drift.dart';
import '../../data/local/repositorios/repositorio_usuarios_drift.dart';
import '../../domain/repositorios/repositorio_animales.dart';
import '../../domain/repositorios/repositorio_fincas.dart';
import '../../domain/repositorios/repositorio_usuarios.dart';
import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_view_model.dart';

final fincasFormularioProvider = Provider<RepositorioFincas>(
  (ref) => RepositorioFincasDrift(ref.watch(baseDeDatosProvider)),
);
final usuariosFormularioProvider = Provider<RepositorioUsuarios>(
  (ref) => RepositorioUsuariosDrift(ref.watch(baseDeDatosProvider)),
);
final formularioAnimalProvider =
    NotifierProvider<FormularioAnimalViewModel, EstadoFormularioAnimal>(
      FormularioAnimalViewModel.new,
    );

class OpcionFormulario {
  const OpcionFormulario(this.id, this.nombre);
  final String id;
  final String nombre;
}

class EstadoFormularioAnimal {
  EstadoFormularioAnimal({
    this.animal,
    Map<String, String> campos = const {},
    Map<String, String> errores = const {},
    List<OpcionFormulario> fincas = const [],
    List<OpcionFormulario> usuarios = const [],
    this.cargando = false,
    this.guardando = false,
    this.errorGeneral,
    this.efectoGuardado = 0,
    this.revision = 0,
  }) : campos = Map.unmodifiable(campos),
       errores = Map.unmodifiable(errores),
       fincas = List.unmodifiable(fincas),
       usuarios = List.unmodifiable(usuarios);
  final AnimalPresentacion? animal;
  final Map<String, String> campos, errores;
  final List<OpcionFormulario> fincas, usuarios;
  final bool cargando, guardando;
  final String? errorGeneral;
  final int efectoGuardado, revision;
  EstadoFormularioAnimal copyWith({
    AnimalPresentacion? animal,
    Map<String, String>? campos,
    Map<String, String>? errores,
    List<OpcionFormulario>? fincas,
    List<OpcionFormulario>? usuarios,
    bool? cargando,
    bool? guardando,
    String? errorGeneral,
    bool limpiarError = false,
    int? efectoGuardado,
    int? revision,
  }) => EstadoFormularioAnimal(
    animal: animal ?? this.animal,
    campos: campos ?? this.campos,
    errores: errores ?? this.errores,
    fincas: fincas ?? this.fincas,
    usuarios: usuarios ?? this.usuarios,
    cargando: cargando ?? this.cargando,
    guardando: guardando ?? this.guardando,
    errorGeneral: limpiarError ? null : errorGeneral ?? this.errorGeneral,
    efectoGuardado: efectoGuardado ?? this.efectoGuardado,
    revision: revision ?? this.revision,
  );
}

sealed class EventoFormularioAnimal {
  const EventoFormularioAnimal();
}

class AbrirFormularioAnimal extends EventoFormularioAnimal {
  const AbrirFormularioAnimal(this.animal);
  final AnimalPresentacion? animal;
}

class CambiarValorFormulario extends EventoFormularioAnimal {
  const CambiarValorFormulario(this.campo, this.valor);
  final String campo, valor;
}

class RecargarOpcionesAnimal extends EventoFormularioAnimal {
  const RecargarOpcionesAnimal();
}

class GuardarFormularioAnimal extends EventoFormularioAnimal {
  const GuardarFormularioAnimal();
}

class ConsumirGuardadoAnimal extends EventoFormularioAnimal {
  const ConsumirGuardadoAnimal(this.id);
  final int id;
}

String fechaParaCampo(DateTime? fecha) => fecha == null
    ? ''
    : '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year.toString().padLeft(4, '0')}';
DateTime? _leerFecha(String valor) {
  final partes = valor.split('/');
  if (partes.length != 3 ||
      partes[0].length != 2 ||
      partes[1].length != 2 ||
      partes[2].length != 4) {
    return null;
  }
  final d = int.tryParse(partes[0]),
      m = int.tryParse(partes[1]),
      a = int.tryParse(partes[2]);
  if (d == null ||
      m == null ||
      a == null ||
      a < 1900 ||
      m < 1 ||
      m > 12 ||
      d < 1 ||
      d > 31) {
    return null;
  }
  final fecha = DateTime(a, m, d);
  return fecha.year == a && fecha.month == m && fecha.day == d ? fecha : null;
}

class FormularioAnimalViewModel extends Notifier<EstadoFormularioAnimal> {
  int _revision = 0;
  int _ultimoEfecto = 0;
  @override
  EstadoFormularioAnimal build() => EstadoFormularioAnimal();

  Future<void> _cargarOpciones(int revision) async {
    try {
      final fincas = await ref.read(fincasFormularioProvider).listar();
      final usuarios = await ref.read(usuariosFormularioProvider).listar();
      if (!ref.mounted || revision != _revision) return;
      state = state.copyWith(
        cargando: false,
        limpiarError: true,
        fincas: fincas
            .map((f) => OpcionFormulario(f.idFinca, f.nombre))
            .toList(),
        usuarios: usuarios
            .where((u) => u.estado.trim().toLowerCase() == 'activo')
            .map(
              (u) => OpcionFormulario(u.idUsuario, '${u.nombre} ${u.apellido}'),
            )
            .toList(),
      );
    } catch (_) {
      if (ref.mounted && revision == _revision) {
        state = state.copyWith(
          cargando: false,
          errorGeneral: 'No se pudieron cargar las fincas y responsables.',
        );
      }
    }
  }

  Future<void> onEvent(EventoFormularioAnimal evento) async {
    switch (evento) {
      case AbrirFormularioAnimal(:final animal):
        final revision = ++_revision;
        state = EstadoFormularioAnimal(
          animal: animal,
          revision: revision,
          cargando: true,
          campos: {
            'codigo': animal?.codigoInterno ?? '',
            'nombre': animal?.nombre ?? '',
            'arete': animal?.arete ?? '',
            'sexo': animal?.sexo ?? '',
            'categoria': animal?.categoria ?? '',
            'precision': animal?.precisionFechaNacimiento ?? 'desconocida',
            'fecha': fechaParaCampo(animal?.fechaNacimiento),
            'finca': animal?.idFincaActual ?? '',
            'usuario': '',
          },
        );
        if (animal != null) {
          state = state.copyWith(cargando: false);
          return;
        }
        await _cargarOpciones(revision);
      case RecargarOpcionesAnimal():
        if (state.animal != null || state.guardando) return;
        await _cargarOpciones(_revision);
      case CambiarValorFormulario(:final campo, :final valor):
        if (state.guardando) return;
        final campos = {...state.campos, campo: valor};
        final errores = {...state.errores}..remove(campo);
        state = state.copyWith(
          campos: campos,
          errores: errores,
          limpiarError: true,
        );
      case GuardarFormularioAnimal():
        if (state.guardando || state.cargando) return;
        final revision = _revision;
        final c = state.campos;
        final errores = <String, String>{};
        for (final campo in [
          'codigo',
          'sexo',
          'categoria',
          'precision',
          if (state.animal == null) ...['finca', 'usuario'],
        ]) {
          if ((c[campo] ?? '').trim().isEmpty) {
            errores[campo] = 'Este campo es obligatorio.';
          }
        }
        final fechaTexto = (c['fecha'] ?? '').trim();
        final fecha = fechaTexto.isEmpty ? null : _leerFecha(fechaTexto);
        if (fechaTexto.isNotEmpty && fecha == null) {
          errores['fecha'] = 'Escribe una fecha válida: dd/MM/aaaa.';
        }
        if (fecha != null && fecha.isAfter(DateTime.now())) {
          errores['fecha'] = 'La fecha no puede estar en el futuro.';
        }
        if ((c['precision'] == 'exacta' || c['precision'] == 'aproximada') &&
            fecha == null) {
          errores['fecha'] = 'Indica la fecha de nacimiento.';
        }
        if (c['precision'] == 'desconocida' && fechaTexto.isNotEmpty) {
          errores['precision'] = 'Elige si la fecha es exacta o aproximada.';
        }
        if (errores.isNotEmpty) {
          state = state.copyWith(errores: errores, limpiarError: true);
          return;
        }
        state = state.copyWith(
          guardando: true,
          errores: {},
          limpiarError: true,
        );
        final animal = state.animal;
        final datos = DatosAnimal(
          codigoInterno: c['codigo']!.trim(),
          nombre: c['nombre']!.trim().isEmpty ? null : c['nombre']!.trim(),
          arete: c['arete']!.trim().isEmpty ? null : c['arete']!.trim(),
          sexo: c['sexo']!.trim(),
          categoria: c['categoria']!.trim(),
          precisionFechaNacimiento: c['precision']!,
          fechaNacimiento: fecha,
          idPartoOrigen: animal?.idPartoOrigen,
        );
        final vm = ref.read(animalesViewModelProvider.notifier);
        await vm.onEvent(
          animal == null
              ? AgregarAnimal(
                  DatosIngresoAnimal(
                    datos: datos,
                    tipo: TipoIngresoAnimal.altaInicial,
                    fechaIngreso: DateTime.now(),
                    idFinca: c['finca']!,
                    idUsuarioResponsable: c['usuario']!,
                  ),
                )
              : EditarAnimal(animal.idAnimal, datos),
        );
        if (!ref.mounted || revision != _revision) return;
        final resultado = ref.read(animalesViewModelProvider);
        if (resultado.error != null || !resultado.observacionActiva) {
          state = state.copyWith(
            guardando: false,
            errorGeneral:
                resultado.error ?? 'No se pudo guardar. Inténtalo de nuevo.',
          );
        } else {
          state = state.copyWith(
            guardando: false,
            efectoGuardado: ++_ultimoEfecto,
          );
        }
      case ConsumirGuardadoAnimal(:final id):
        if (state.efectoGuardado == id) {
          state = state.copyWith(efectoGuardado: 0);
        }
    }
  }
}
