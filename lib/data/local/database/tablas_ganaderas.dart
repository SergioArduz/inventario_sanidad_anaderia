import 'package:drift/drift.dart';

import '../../../domain/models/modelos_ganaderos.dart';

/// Los metadatos conservan el instante exacto y se leen siempre en UTC.
class UtcTimestampConverter extends TypeConverter<DateTime, int> {
  const UtcTimestampConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMicrosecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.microsecondsSinceEpoch;
}

mixin CamposSincronizacion on Table {
  TextColumn get estadoSync => text()
      .withDefault(const Constant('pendiente'))
      .check(
        const CustomExpression<bool>(
          "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
        ),
      )();
  IntColumn get fechaActualizacion =>
      integer().map(const UtcTimestampConverter())();
  IntColumn get versionServidor => integer().nullable()();
  IntColumn get fechaEliminacion =>
      integer().map(const UtcTimestampConverter()).nullable()();
}

@UseRowClass(Finca)
class Fincas extends Table with CamposSincronizacion {
  TextColumn get idFinca => text()();
  TextColumn get nombre => text()();
  TextColumn get municipio => text()();
  TextColumn get comunidad => text().nullable()();
  TextColumn get descripcion => text().nullable()();

  @override
  Set<Column> get primaryKey => {idFinca};
}

@UseRowClass(Usuario)
class Usuarios extends Table with CamposSincronizacion {
  TextColumn get idUsuario => text()();
  TextColumn get nombre => text()();
  TextColumn get apellido => text()();
  TextColumn get telefono => text().nullable()();
  TextColumn get estado => text()();
  TextColumn get rolGeneral => text()();

  @override
  Set<Column> get primaryKey => {idUsuario};
}

@UseRowClass(AsignacionFinca)
class AsignacionesFinca extends Table with CamposSincronizacion {
  TextColumn get idAsignacion => text()();
  TextColumn get idFinca => text().references(Fincas, #idFinca)();
  TextColumn get idUsuario => text().references(Usuarios, #idUsuario)();
  TextColumn get rolEnFinca => text()();
  DateTimeColumn get fechaAsignacion => dateTime()();
  TextColumn get estado => text()();

  @override
  Set<Column> get primaryKey => {idAsignacion};
}

@UseRowClass(Animal)
class Animales extends Table with CamposSincronizacion {
  TextColumn get idAnimal => text()();
  TextColumn get idFincaActual => text().references(Fincas, #idFinca)();

  // Una cría puede vincularse al evento de parto de su madre.
  TextColumn get idPartoOrigen =>
      text().nullable().references(EventosReproductivos, #idEvento)();

  TextColumn get codigoInterno => text().unique()();
  TextColumn get nombre => text().nullable()();
  TextColumn get arete => text().nullable()();
  TextColumn get sexo => text()();
  TextColumn get categoria => text()();
  DateTimeColumn get fechaNacimiento => dateTime().nullable()();
  TextColumn get precisionFechaNacimiento => text()();

  @override
  Set<Column> get primaryKey => {idAnimal};
}

@UseRowClass(MovimientoInventario)
class MovimientosInventario extends Table with CamposSincronizacion {
  TextColumn get idMovimiento => text()();
  TextColumn get idAnimal => text().references(Animales, #idAnimal)();
  TextColumn get idFincaOrigen =>
      text().nullable().references(Fincas, #idFinca)();
  TextColumn get idFincaDestino =>
      text().nullable().references(Fincas, #idFinca)();
  TextColumn get idUsuarioResponsable =>
      text().references(Usuarios, #idUsuario)();
  TextColumn get tipoMovimiento => text()();
  DateTimeColumn get fechaMovimiento => dateTime()();
  TextColumn get observaciones => text().nullable()();

  @override
  Set<Column> get primaryKey => {idMovimiento};
}

@UseRowClass(JornadaSanitaria)
class JornadasSanitarias extends Table with CamposSincronizacion {
  TextColumn get idJornada => text()();
  TextColumn get idFinca => text().references(Fincas, #idFinca)();
  TextColumn get idUsuarioResponsable =>
      text().references(Usuarios, #idUsuario)();
  TextColumn get tipoAtencion => text()();
  DateTimeColumn get fechaJornada => dateTime()();
  TextColumn get motivo => text().nullable()();
  TextColumn get observaciones => text().nullable()();

  @override
  Set<Column> get primaryKey => {idJornada};
}

@UseRowClass(AtencionAnimal)
@TableIndex(
  name: 'atencion_animal_realizacion',
  columns: {#idAnimal, #fechaRealizacion},
)
@TableIndex(
  name: 'atencion_animal_proxima',
  columns: {#idAnimal, #fechaProximaIndicada},
)
class AtencionesAnimal extends Table with CamposSincronizacion {
  TextColumn get idAtencion => text()();
  TextColumn get idJornada =>
      text().references(JornadasSanitarias, #idJornada)();
  TextColumn get idAnimal => text().references(Animales, #idAnimal)();
  TextColumn get estadoAtencion => text()();
  DateTimeColumn get fechaRealizacion => dateTime().nullable()();
  TextColumn get producto => text().nullable()();
  TextColumn get responsableAplicacion => text().nullable()();
  DateTimeColumn get fechaProximaIndicada => dateTime().nullable()();
  TextColumn get observaciones => text().nullable()();

  @override
  Set<Column> get primaryKey => {idAtencion};
}

@UseRowClass(EventoReproductivo)
class EventosReproductivos extends Table with CamposSincronizacion {
  TextColumn get idEvento => text()();
  TextColumn get idHembra => text().references(Animales, #idAnimal)();
  TextColumn get idFinca => text().references(Fincas, #idFinca)();
  TextColumn get idUsuarioResponsable =>
      text().references(Usuarios, #idUsuario)();
  TextColumn get tipoEvento => text()();
  DateTimeColumn get fechaEvento => dateTime()();
  TextColumn get precisionFecha => text()();
  DateTimeColumn get fechaProbableParto => dateTime().nullable()();
  TextColumn get observaciones => text().nullable()();

  @override
  Set<Column> get primaryKey => {idEvento};
}

@UseRowClass(Ordeno)
@TableIndex(name: 'ordeno_vaca_fecha', columns: {#idVaca, #fecha})
class Ordenos extends Table with CamposSincronizacion {
  TextColumn get idOrdeno => text()();
  TextColumn get idVaca => text().references(Animales, #idAnimal)();
  TextColumn get idFinca => text().references(Fincas, #idFinca)();
  TextColumn get idUsuarioResponsable =>
      text().references(Usuarios, #idUsuario)();
  DateTimeColumn get fecha => dateTime()();
  TextColumn get turno => text()();
  RealColumn get litros =>
      real().check(const CustomExpression<bool>('litros > 0'))();
  TextColumn get observaciones => text().nullable()();

  @override
  Set<Column> get primaryKey => {idOrdeno};
}

@UseRowClass(EvidenciaFotografica)
class EvidenciasFotograficas extends Table with CamposSincronizacion {
  TextColumn get idEvidencia => text()();
  TextColumn get idAnimal =>
      text().nullable().references(Animales, #idAnimal)();
  TextColumn get idAtencion =>
      text().nullable().references(AtencionesAnimal, #idAtencion)();
  DateTimeColumn get fechaCaptura => dateTime()();
  TextColumn get descripcion => text().nullable()();
  TextColumn get rutaLocal => text().nullable()();
  TextColumn get referenciaRemota => text().nullable()();

  @override
  Set<Column> get primaryKey => {idEvidencia};

  @override
  List<String> get customConstraints => [
    'CHECK ((id_animal IS NULL) <> (id_atencion IS NULL))',
  ];
}
