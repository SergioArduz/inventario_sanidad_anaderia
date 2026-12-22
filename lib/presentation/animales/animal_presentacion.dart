import 'package:equatable/equatable.dart';

import '../../domain/models/modelos_ganaderos.dart';
import '../../domain/repositorios/repositorio_animales.dart';

/// Copia inmutable de una ficha del dominio, incluidos sus metadatos.
final class AnimalPresentacion extends Equatable {
  const AnimalPresentacion({
    required this.idAnimal,
    required this.idFincaActual,
    required this.codigoInterno,
    required this.sexo,
    required this.categoria,
    required this.precisionFechaNacimiento,
    required this.fechaActualizacion,
    required this.estadoSync,
    this.idPartoOrigen,
    this.nombre,
    this.arete,
    this.fechaNacimiento,
    this.versionServidor,
    this.fechaEliminacion,
  });

  factory AnimalPresentacion.desdeAnimal(Animal animal) => AnimalPresentacion(
    idAnimal: animal.idAnimal,
    idFincaActual: animal.idFincaActual,
    idPartoOrigen: animal.idPartoOrigen,
    codigoInterno: animal.codigoInterno,
    nombre: animal.nombre,
    arete: animal.arete,
    sexo: animal.sexo,
    categoria: animal.categoria,
    fechaNacimiento: animal.fechaNacimiento,
    precisionFechaNacimiento: animal.precisionFechaNacimiento,
    estadoSync: animal.estadoSync,
    fechaActualizacion: animal.fechaActualizacion,
    versionServidor: animal.versionServidor,
    fechaEliminacion: animal.fechaEliminacion,
  );

  final String idAnimal;
  final String idFincaActual;
  final String? idPartoOrigen;
  final String codigoInterno;
  final String? nombre;
  final String? arete;
  final String sexo;
  final String categoria;
  final DateTime? fechaNacimiento;
  final String precisionFechaNacimiento;
  final String estadoSync;
  final DateTime fechaActualizacion;
  final int? versionServidor;
  final DateTime? fechaEliminacion;

  @override
  List<Object?> get props => [
    idAnimal,
    idFincaActual,
    idPartoOrigen,
    codigoInterno,
    nombre,
    arete,
    sexo,
    categoria,
    fechaNacimiento,
    precisionFechaNacimiento,
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
  ];
}

/// Campos editables de la ficha; la finca solo cambia mediante movimientos.
final class DatosAnimal extends Equatable {
  const DatosAnimal({
    required this.codigoInterno,
    required this.sexo,
    required this.categoria,
    required this.precisionFechaNacimiento,
    this.nombre,
    this.arete,
    this.fechaNacimiento,
    this.idPartoOrigen,
  });

  final String codigoInterno;
  final String sexo;
  final String categoria;
  final String precisionFechaNacimiento;
  final String? nombre;
  final String? arete;
  final DateTime? fechaNacimiento;
  final String? idPartoOrigen;

  @override
  List<Object?> get props => [
    codigoInterno,
    sexo,
    categoria,
    precisionFechaNacimiento,
    nombre,
    arete,
    fechaNacimiento,
    idPartoOrigen,
  ];
}

/// Información necesaria para registrar la ficha y su movimiento inicial.
final class DatosIngresoAnimal extends Equatable {
  const DatosIngresoAnimal({
    required this.datos,
    required this.tipo,
    required this.fechaIngreso,
    required this.idFinca,
    required this.idUsuarioResponsable,
    this.observaciones,
  });

  final DatosAnimal datos;
  final TipoIngresoAnimal tipo;
  final DateTime fechaIngreso;
  final String idFinca;
  final String idUsuarioResponsable;
  final String? observaciones;

  @override
  List<Object?> get props => [
    datos,
    tipo,
    fechaIngreso,
    idFinca,
    idUsuarioResponsable,
    observaciones,
  ];
}
