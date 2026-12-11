import 'package:equatable/equatable.dart';

import 'animal_presentacion.dart';

const _sinCambio = Object();

/// Valores introducidos en la demostración; cada cambio llega como evento.
final class FormularioAnimalState extends Equatable {
  const FormularioAnimalState({
    this.idFinca = '',
    this.idUsuarioResponsable = '',
    this.codigoInterno = '',
    this.nombre = '',
    this.arete = '',
    this.sexo = '',
    this.categoria = '',
    this.precisionFechaNacimiento = '',
  });

  final String idFinca, idUsuarioResponsable, codigoInterno, nombre, arete;
  final String sexo, categoria, precisionFechaNacimiento;

  FormularioAnimalState copyWith({
    String? idFinca,
    String? idUsuarioResponsable,
    String? codigoInterno,
    String? nombre,
    String? arete,
    String? sexo,
    String? categoria,
    String? precisionFechaNacimiento,
  }) => FormularioAnimalState(
    idFinca: idFinca ?? this.idFinca,
    idUsuarioResponsable: idUsuarioResponsable ?? this.idUsuarioResponsable,
    codigoInterno: codigoInterno ?? this.codigoInterno,
    nombre: nombre ?? this.nombre,
    arete: arete ?? this.arete,
    sexo: sexo ?? this.sexo,
    categoria: categoria ?? this.categoria,
    precisionFechaNacimiento:
        precisionFechaNacimiento ?? this.precisionFechaNacimiento,
  );

  @override
  List<Object?> get props => [
    idFinca,
    idUsuarioResponsable,
    codigoInterno,
    nombre,
    arete,
    sexo,
    categoria,
    precisionFechaNacimiento,
  ];
}

/// Reserva de estado para el módulo posterior; aún no contiene lógica.
final class ActiveRecallState extends Equatable {
  const ActiveRecallState({
    this.tarjetaActual,
    this.respuestaRevelada = false,
    this.autoevaluacion,
  });

  final String? tarjetaActual;
  final bool respuestaRevelada;
  final String? autoevaluacion;

  ActiveRecallState copyWith({
    Object? tarjetaActual = _sinCambio,
    bool? respuestaRevelada,
    Object? autoevaluacion = _sinCambio,
  }) => ActiveRecallState(
    tarjetaActual: identical(tarjetaActual, _sinCambio)
        ? this.tarjetaActual
        : tarjetaActual as String?,
    respuestaRevelada: respuestaRevelada ?? this.respuestaRevelada,
    autoevaluacion: identical(autoevaluacion, _sinCambio)
        ? this.autoevaluacion
        : autoevaluacion as String?,
  );

  @override
  List<Object?> get props => [tarjetaActual, respuestaRevelada, autoevaluacion];
}

/// Una instantánea defensiva: la lista y sus elementos son inmutables.
final class AnimalesState extends Equatable {
  AnimalesState({
    List<AnimalPresentacion> animales = const [],
    this.cargando = false,
    this.error,
    this.busqueda = '',
    this.animalSeleccionado,
    this.animalPendienteDeEliminar,
    this.activeRecall = const ActiveRecallState(),
    this.formulario = const FormularioAnimalState(),
    this.revisionFormulario = 0,
    this.observacionActiva = false,
  }) : animales = List.unmodifiable(animales);

  final List<AnimalPresentacion> animales;
  final bool cargando;
  final String? error;
  final String busqueda;
  final AnimalPresentacion? animalSeleccionado;
  final AnimalPresentacion? animalPendienteDeEliminar;
  final ActiveRecallState activeRecall;
  final FormularioAnimalState formulario;
  final int revisionFormulario;
  final bool observacionActiva;

  AnimalesState copyWith({
    List<AnimalPresentacion>? animales,
    bool? cargando,
    Object? error = _sinCambio,
    String? busqueda,
    Object? animalSeleccionado = _sinCambio,
    Object? animalPendienteDeEliminar = _sinCambio,
    ActiveRecallState? activeRecall,
    FormularioAnimalState? formulario,
    int? revisionFormulario,
    bool? observacionActiva,
  }) => AnimalesState(
    animales: animales ?? this.animales,
    cargando: cargando ?? this.cargando,
    error: identical(error, _sinCambio) ? this.error : error as String?,
    busqueda: busqueda ?? this.busqueda,
    animalSeleccionado: identical(animalSeleccionado, _sinCambio)
        ? this.animalSeleccionado
        : animalSeleccionado as AnimalPresentacion?,
    animalPendienteDeEliminar: identical(animalPendienteDeEliminar, _sinCambio)
        ? this.animalPendienteDeEliminar
        : animalPendienteDeEliminar as AnimalPresentacion?,
    activeRecall: activeRecall ?? this.activeRecall,
    formulario: formulario ?? this.formulario,
    revisionFormulario: revisionFormulario ?? this.revisionFormulario,
    observacionActiva: observacionActiva ?? this.observacionActiva,
  );

  @override
  List<Object?> get props => [
    animales,
    cargando,
    error,
    busqueda,
    animalSeleccionado,
    animalPendienteDeEliminar,
    activeRecall,
    formulario,
    revisionFormulario,
    observacionActiva,
  ];
}
