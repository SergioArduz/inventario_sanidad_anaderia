/// Metadatos comunes de los registros que podrán sincronizarse.
abstract class RegistroSincronizable {
  String estadoSync;
  DateTime fechaActualizacion;
  int? versionServidor;
  DateTime? fechaEliminacion;

  RegistroSincronizable({
    this.estadoSync = 'pendiente',
    required this.fechaActualizacion,
    this.versionServidor,
    this.fechaEliminacion,
  });
}

class Finca extends RegistroSincronizable {
  String idFinca;
  String nombre;
  String municipio;
  String? comunidad;
  String? descripcion;

  Finca({
    required this.idFinca,
    required this.nombre,
    required this.municipio,
    this.comunidad,
    this.descripcion,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

class Usuario extends RegistroSincronizable {
  String idUsuario;
  String nombre;
  String apellido;
  String? telefono;
  String estado;
  String rolGeneral;

  Usuario({
    required this.idUsuario,
    required this.nombre,
    required this.apellido,
    this.telefono,
    required this.estado,
    required this.rolGeneral,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

/// Vincula un usuario a una finca con su rol y estado en esa finca.
class AsignacionFinca extends RegistroSincronizable {
  String idAsignacion;
  String idFinca;
  String idUsuario;
  String rolEnFinca;
  DateTime fechaAsignacion;
  String estado;

  AsignacionFinca({
    required this.idAsignacion,
    required this.idFinca,
    required this.idUsuario,
    required this.rolEnFinca,
    required this.fechaAsignacion,
    required this.estado,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

/// La ficha individual se conserva con su historial.
class Animal extends RegistroSincronizable {
  String idAnimal;
  String idFincaActual;
  String? idPartoOrigen;
  String codigoInterno;
  String? nombre;
  String? arete;
  String sexo;
  String categoria;
  DateTime? fechaNacimiento;
  String precisionFechaNacimiento;

  Animal({
    required this.idAnimal,
    required this.idFincaActual,
    this.idPartoOrigen,
    required this.codigoInterno,
    this.nombre,
    this.arete,
    required this.sexo,
    required this.categoria,
    this.fechaNacimiento,
    required this.precisionFechaNacimiento,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

class MovimientoInventario extends RegistroSincronizable {
  String idMovimiento;
  String idAnimal;
  String? idFincaOrigen;
  String? idFincaDestino;
  String idUsuarioResponsable;
  String tipoMovimiento;
  DateTime fechaMovimiento;
  String? observaciones;

  MovimientoInventario({
    required this.idMovimiento,
    required this.idAnimal,
    this.idFincaOrigen,
    this.idFincaDestino,
    required this.idUsuarioResponsable,
    required this.tipoMovimiento,
    required this.fechaMovimiento,
    this.observaciones,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

/// Agrupa las atenciones sanitarias realizadas o planificadas en una finca.
class JornadaSanitaria extends RegistroSincronizable {
  String idJornada;
  String idFinca;
  String idUsuarioResponsable;
  String tipoAtencion;
  DateTime fechaJornada;
  String? motivo;
  String? observaciones;

  JornadaSanitaria({
    required this.idJornada,
    required this.idFinca,
    required this.idUsuarioResponsable,
    required this.tipoAtencion,
    required this.fechaJornada,
    this.motivo,
    this.observaciones,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

/// Registra la atención de un animal en una jornada sanitaria.
class AtencionAnimal extends RegistroSincronizable {
  String idAtencion;
  String idJornada;
  String idAnimal;
  String estadoAtencion;
  DateTime? fechaRealizacion;
  String? producto;
  String? responsableAplicacion;
  DateTime? fechaProximaIndicada;
  String? observaciones;

  AtencionAnimal({
    required this.idAtencion,
    required this.idJornada,
    required this.idAnimal,
    required this.estadoAtencion,
    this.fechaRealizacion,
    this.producto,
    this.responsableAplicacion,
    this.fechaProximaIndicada,
    this.observaciones,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

class EventoReproductivo extends RegistroSincronizable {
  String idEvento;
  String idHembra;
  String idFinca;
  String idUsuarioResponsable;
  String tipoEvento;
  DateTime fechaEvento;
  String precisionFecha;
  DateTime? fechaProbableParto;
  String? observaciones;

  EventoReproductivo({
    required this.idEvento,
    required this.idHembra,
    required this.idFinca,
    required this.idUsuarioResponsable,
    required this.tipoEvento,
    required this.fechaEvento,
    required this.precisionFecha,
    this.fechaProbableParto,
    this.observaciones,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

class Ordeno extends RegistroSincronizable {
  String idOrdeno;
  String idVaca;
  String idFinca;
  String idUsuarioResponsable;
  DateTime fecha;
  String turno;
  double litros;
  String? observaciones;

  Ordeno({
    required this.idOrdeno,
    required this.idVaca,
    required this.idFinca,
    required this.idUsuarioResponsable,
    required this.fecha,
    required this.turno,
    required this.litros,
    this.observaciones,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}

/// SQLite exige un único propietario, animal o atención sanitaria.
class EvidenciaFotografica extends RegistroSincronizable {
  String idEvidencia;
  String? idAnimal;
  String? idAtencion;
  DateTime fechaCaptura;
  String? descripcion;
  String? rutaLocal;
  String? referenciaRemota;

  EvidenciaFotografica({
    required this.idEvidencia,
    this.idAnimal,
    this.idAtencion,
    required this.fechaCaptura,
    this.descripcion,
    this.rutaLocal,
    this.referenciaRemota,
    required super.fechaActualizacion,
    super.estadoSync,
    super.versionServidor,
    super.fechaEliminacion,
  });
}
