import 'package:equatable/equatable.dart';

import 'animal_presentacion.dart';

sealed class AnimalesEvent extends Equatable {
  const AnimalesEvent();
  @override
  List<Object?> get props => [];
}

enum CampoFormularioAnimal {
  idFinca,
  idUsuarioResponsable,
  codigoInterno,
  nombre,
  arete,
  sexo,
  categoria,
  precisionFechaNacimiento,
}

final class CambiarCampoAnimal extends AnimalesEvent {
  const CambiarCampoAnimal(this.campo, this.valor);
  final CampoFormularioAnimal campo;
  final String valor;
  @override
  List<Object?> get props => [campo, valor];
}

final class CargarAnimales extends AnimalesEvent {
  const CargarAnimales();
}

final class BuscarAnimales extends AnimalesEvent {
  const BuscarAnimales(this.texto);
  final String texto;
  @override
  List<Object?> get props => [texto];
}

final class AgregarAnimal extends AnimalesEvent {
  const AgregarAnimal(this.datos);
  final DatosIngresoAnimal datos;
  @override
  List<Object?> get props => [datos];
}

final class EditarAnimal extends AnimalesEvent {
  const EditarAnimal(this.idAnimal, this.datos);
  final String idAnimal;
  final DatosAnimal datos;
  @override
  List<Object?> get props => [idAnimal, datos];
}

final class SolicitarEliminarAnimal extends AnimalesEvent {
  const SolicitarEliminarAnimal(this.idAnimal);
  final String idAnimal;
  @override
  List<Object?> get props => [idAnimal];
}

final class ConfirmarEliminarAnimal extends AnimalesEvent {
  const ConfirmarEliminarAnimal(
    this.idAnimal, {
    required this.idUsuarioResponsable,
    required this.tipoMovimiento,
    required this.fechaMovimiento,
    this.observaciones,
  });
  final String idAnimal;
  final String idUsuarioResponsable;
  final String tipoMovimiento;
  final DateTime fechaMovimiento;
  final String? observaciones;
  @override
  List<Object?> get props => [
    idAnimal,
    idUsuarioResponsable,
    tipoMovimiento,
    fechaMovimiento,
    observaciones,
  ];
}

final class CancelarEliminacion extends AnimalesEvent {
  const CancelarEliminacion();
}

final class SeleccionarAnimal extends AnimalesEvent {
  const SeleccionarAnimal(this.idAnimal);
  final String idAnimal;
  @override
  List<Object?> get props => [idAnimal];
}

final class LimpiarError extends AnimalesEvent {
  const LimpiarError();
}
