// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_de_datos.dart';

// ignore_for_file: type=lint
class $FincasTable extends Fincas with TableInfo<$FincasTable, Finca> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FincasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion = GeneratedColumn<int>(
    'fecha_actualizacion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($FincasTable.$converterfechaActualizacion);
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($FincasTable.$converterfechaEliminacionn);
  static const VerificationMeta _idFincaMeta = const VerificationMeta(
    'idFinca',
  );
  @override
  late final GeneratedColumn<String> idFinca = GeneratedColumn<String>(
    'id_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _municipioMeta = const VerificationMeta(
    'municipio',
  );
  @override
  late final GeneratedColumn<String> municipio = GeneratedColumn<String>(
    'municipio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _comunidadMeta = const VerificationMeta(
    'comunidad',
  );
  @override
  late final GeneratedColumn<String> comunidad = GeneratedColumn<String>(
    'comunidad',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  @override
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idFinca,
    nombre,
    municipio,
    comunidad,
    descripcion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fincas';
  @override
  VerificationContext validateIntegrity(
    Insertable<Finca> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_finca')) {
      context.handle(
        _idFincaMeta,
        idFinca.isAcceptableOrUnknown(data['id_finca']!, _idFincaMeta),
      );
    } else if (isInserting) {
      context.missing(_idFincaMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('municipio')) {
      context.handle(
        _municipioMeta,
        municipio.isAcceptableOrUnknown(data['municipio']!, _municipioMeta),
      );
    } else if (isInserting) {
      context.missing(_municipioMeta);
    }
    if (data.containsKey('comunidad')) {
      context.handle(
        _comunidadMeta,
        comunidad.isAcceptableOrUnknown(data['comunidad']!, _comunidadMeta),
      );
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idFinca};
  @override
  Finca map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Finca(
      idFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      municipio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}municipio'],
      )!,
      comunidad: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comunidad'],
      ),
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      ),
      fechaActualizacion: $FincasTable.$converterfechaActualizacion.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_actualizacion'],
        )!,
      ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $FincasTable.$converterfechaEliminacionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_eliminacion'],
        ),
      ),
    );
  }

  @override
  $FincasTable createAlias(String alias) {
    return $FincasTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class FincasCompanion extends UpdateCompanion<Finca> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idFinca;
  final Value<String> nombre;
  final Value<String> municipio;
  final Value<String?> comunidad;
  final Value<String?> descripcion;
  final Value<int> rowid;
  const FincasCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idFinca = const Value.absent(),
    this.nombre = const Value.absent(),
    this.municipio = const Value.absent(),
    this.comunidad = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FincasCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idFinca,
    required String nombre,
    required String municipio,
    this.comunidad = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idFinca = Value(idFinca),
       nombre = Value(nombre),
       municipio = Value(municipio);
  static Insertable<Finca> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idFinca,
    Expression<String>? nombre,
    Expression<String>? municipio,
    Expression<String>? comunidad,
    Expression<String>? descripcion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idFinca != null) 'id_finca': idFinca,
      if (nombre != null) 'nombre': nombre,
      if (municipio != null) 'municipio': municipio,
      if (comunidad != null) 'comunidad': comunidad,
      if (descripcion != null) 'descripcion': descripcion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FincasCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idFinca,
    Value<String>? nombre,
    Value<String>? municipio,
    Value<String?>? comunidad,
    Value<String?>? descripcion,
    Value<int>? rowid,
  }) {
    return FincasCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idFinca: idFinca ?? this.idFinca,
      nombre: nombre ?? this.nombre,
      municipio: municipio ?? this.municipio,
      comunidad: comunidad ?? this.comunidad,
      descripcion: descripcion ?? this.descripcion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $FincasTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $FincasTable.$converterfechaEliminacionn.toSql(fechaEliminacion.value),
      );
    }
    if (idFinca.present) {
      map['id_finca'] = Variable<String>(idFinca.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (municipio.present) {
      map['municipio'] = Variable<String>(municipio.value);
    }
    if (comunidad.present) {
      map['comunidad'] = Variable<String>(comunidad.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FincasCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idFinca: $idFinca, ')
          ..write('nombre: $nombre, ')
          ..write('municipio: $municipio, ')
          ..write('comunidad: $comunidad, ')
          ..write('descripcion: $descripcion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UsuariosTable extends Usuarios with TableInfo<$UsuariosTable, Usuario> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsuariosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion = GeneratedColumn<int>(
    'fecha_actualizacion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($UsuariosTable.$converterfechaActualizacion);
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($UsuariosTable.$converterfechaEliminacionn);
  static const VerificationMeta _idUsuarioMeta = const VerificationMeta(
    'idUsuario',
  );
  @override
  late final GeneratedColumn<String> idUsuario = GeneratedColumn<String>(
    'id_usuario',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apellidoMeta = const VerificationMeta(
    'apellido',
  );
  @override
  late final GeneratedColumn<String> apellido = GeneratedColumn<String>(
    'apellido',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _telefonoMeta = const VerificationMeta(
    'telefono',
  );
  @override
  late final GeneratedColumn<String> telefono = GeneratedColumn<String>(
    'telefono',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rolGeneralMeta = const VerificationMeta(
    'rolGeneral',
  );
  @override
  late final GeneratedColumn<String> rolGeneral = GeneratedColumn<String>(
    'rol_general',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idUsuario,
    nombre,
    apellido,
    telefono,
    estado,
    rolGeneral,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usuarios';
  @override
  VerificationContext validateIntegrity(
    Insertable<Usuario> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_usuario')) {
      context.handle(
        _idUsuarioMeta,
        idUsuario.isAcceptableOrUnknown(data['id_usuario']!, _idUsuarioMeta),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('apellido')) {
      context.handle(
        _apellidoMeta,
        apellido.isAcceptableOrUnknown(data['apellido']!, _apellidoMeta),
      );
    } else if (isInserting) {
      context.missing(_apellidoMeta);
    }
    if (data.containsKey('telefono')) {
      context.handle(
        _telefonoMeta,
        telefono.isAcceptableOrUnknown(data['telefono']!, _telefonoMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    } else if (isInserting) {
      context.missing(_estadoMeta);
    }
    if (data.containsKey('rol_general')) {
      context.handle(
        _rolGeneralMeta,
        rolGeneral.isAcceptableOrUnknown(data['rol_general']!, _rolGeneralMeta),
      );
    } else if (isInserting) {
      context.missing(_rolGeneralMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idUsuario};
  @override
  Usuario map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Usuario(
      idUsuario: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      apellido: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}apellido'],
      )!,
      telefono: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telefono'],
      ),
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      rolGeneral: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rol_general'],
      )!,
      fechaActualizacion: $UsuariosTable.$converterfechaActualizacion.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_actualizacion'],
        )!,
      ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $UsuariosTable.$converterfechaEliminacionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_eliminacion'],
        ),
      ),
    );
  }

  @override
  $UsuariosTable createAlias(String alias) {
    return $UsuariosTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class UsuariosCompanion extends UpdateCompanion<Usuario> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idUsuario;
  final Value<String> nombre;
  final Value<String> apellido;
  final Value<String?> telefono;
  final Value<String> estado;
  final Value<String> rolGeneral;
  final Value<int> rowid;
  const UsuariosCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idUsuario = const Value.absent(),
    this.nombre = const Value.absent(),
    this.apellido = const Value.absent(),
    this.telefono = const Value.absent(),
    this.estado = const Value.absent(),
    this.rolGeneral = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsuariosCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idUsuario,
    required String nombre,
    required String apellido,
    this.telefono = const Value.absent(),
    required String estado,
    required String rolGeneral,
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idUsuario = Value(idUsuario),
       nombre = Value(nombre),
       apellido = Value(apellido),
       estado = Value(estado),
       rolGeneral = Value(rolGeneral);
  static Insertable<Usuario> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idUsuario,
    Expression<String>? nombre,
    Expression<String>? apellido,
    Expression<String>? telefono,
    Expression<String>? estado,
    Expression<String>? rolGeneral,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idUsuario != null) 'id_usuario': idUsuario,
      if (nombre != null) 'nombre': nombre,
      if (apellido != null) 'apellido': apellido,
      if (telefono != null) 'telefono': telefono,
      if (estado != null) 'estado': estado,
      if (rolGeneral != null) 'rol_general': rolGeneral,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsuariosCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idUsuario,
    Value<String>? nombre,
    Value<String>? apellido,
    Value<String?>? telefono,
    Value<String>? estado,
    Value<String>? rolGeneral,
    Value<int>? rowid,
  }) {
    return UsuariosCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idUsuario: idUsuario ?? this.idUsuario,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      telefono: telefono ?? this.telefono,
      estado: estado ?? this.estado,
      rolGeneral: rolGeneral ?? this.rolGeneral,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $UsuariosTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $UsuariosTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idUsuario.present) {
      map['id_usuario'] = Variable<String>(idUsuario.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (apellido.present) {
      map['apellido'] = Variable<String>(apellido.value);
    }
    if (telefono.present) {
      map['telefono'] = Variable<String>(telefono.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (rolGeneral.present) {
      map['rol_general'] = Variable<String>(rolGeneral.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsuariosCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idUsuario: $idUsuario, ')
          ..write('nombre: $nombre, ')
          ..write('apellido: $apellido, ')
          ..write('telefono: $telefono, ')
          ..write('estado: $estado, ')
          ..write('rolGeneral: $rolGeneral, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AsignacionesFincaTable extends AsignacionesFinca
    with TableInfo<$AsignacionesFincaTable, AsignacionFinca> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AsignacionesFincaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $AsignacionesFincaTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $AsignacionesFincaTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idAsignacionMeta = const VerificationMeta(
    'idAsignacion',
  );
  @override
  late final GeneratedColumn<String> idAsignacion = GeneratedColumn<String>(
    'id_asignacion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idFincaMeta = const VerificationMeta(
    'idFinca',
  );
  @override
  late final GeneratedColumn<String> idFinca = GeneratedColumn<String>(
    'id_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idUsuarioMeta = const VerificationMeta(
    'idUsuario',
  );
  @override
  late final GeneratedColumn<String> idUsuario = GeneratedColumn<String>(
    'id_usuario',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES usuarios (id_usuario)',
    ),
  );
  static const VerificationMeta _rolEnFincaMeta = const VerificationMeta(
    'rolEnFinca',
  );
  @override
  late final GeneratedColumn<String> rolEnFinca = GeneratedColumn<String>(
    'rol_en_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaAsignacionMeta = const VerificationMeta(
    'fechaAsignacion',
  );
  @override
  late final GeneratedColumn<DateTime> fechaAsignacion =
      GeneratedColumn<DateTime>(
        'fecha_asignacion',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idAsignacion,
    idFinca,
    idUsuario,
    rolEnFinca,
    fechaAsignacion,
    estado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'asignaciones_finca';
  @override
  VerificationContext validateIntegrity(
    Insertable<AsignacionFinca> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_asignacion')) {
      context.handle(
        _idAsignacionMeta,
        idAsignacion.isAcceptableOrUnknown(
          data['id_asignacion']!,
          _idAsignacionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idAsignacionMeta);
    }
    if (data.containsKey('id_finca')) {
      context.handle(
        _idFincaMeta,
        idFinca.isAcceptableOrUnknown(data['id_finca']!, _idFincaMeta),
      );
    } else if (isInserting) {
      context.missing(_idFincaMeta);
    }
    if (data.containsKey('id_usuario')) {
      context.handle(
        _idUsuarioMeta,
        idUsuario.isAcceptableOrUnknown(data['id_usuario']!, _idUsuarioMeta),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioMeta);
    }
    if (data.containsKey('rol_en_finca')) {
      context.handle(
        _rolEnFincaMeta,
        rolEnFinca.isAcceptableOrUnknown(
          data['rol_en_finca']!,
          _rolEnFincaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rolEnFincaMeta);
    }
    if (data.containsKey('fecha_asignacion')) {
      context.handle(
        _fechaAsignacionMeta,
        fechaAsignacion.isAcceptableOrUnknown(
          data['fecha_asignacion']!,
          _fechaAsignacionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaAsignacionMeta);
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    } else if (isInserting) {
      context.missing(_estadoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAsignacion};
  @override
  AsignacionFinca map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AsignacionFinca(
      idAsignacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_asignacion'],
      )!,
      idFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca'],
      )!,
      idUsuario: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario'],
      )!,
      rolEnFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rol_en_finca'],
      )!,
      fechaAsignacion: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_asignacion'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      fechaActualizacion: $AsignacionesFincaTable.$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $AsignacionesFincaTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $AsignacionesFincaTable createAlias(String alias) {
    return $AsignacionesFincaTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class AsignacionesFincaCompanion extends UpdateCompanion<AsignacionFinca> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idAsignacion;
  final Value<String> idFinca;
  final Value<String> idUsuario;
  final Value<String> rolEnFinca;
  final Value<DateTime> fechaAsignacion;
  final Value<String> estado;
  final Value<int> rowid;
  const AsignacionesFincaCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idAsignacion = const Value.absent(),
    this.idFinca = const Value.absent(),
    this.idUsuario = const Value.absent(),
    this.rolEnFinca = const Value.absent(),
    this.fechaAsignacion = const Value.absent(),
    this.estado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AsignacionesFincaCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idAsignacion,
    required String idFinca,
    required String idUsuario,
    required String rolEnFinca,
    required DateTime fechaAsignacion,
    required String estado,
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idAsignacion = Value(idAsignacion),
       idFinca = Value(idFinca),
       idUsuario = Value(idUsuario),
       rolEnFinca = Value(rolEnFinca),
       fechaAsignacion = Value(fechaAsignacion),
       estado = Value(estado);
  static Insertable<AsignacionFinca> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idAsignacion,
    Expression<String>? idFinca,
    Expression<String>? idUsuario,
    Expression<String>? rolEnFinca,
    Expression<DateTime>? fechaAsignacion,
    Expression<String>? estado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idAsignacion != null) 'id_asignacion': idAsignacion,
      if (idFinca != null) 'id_finca': idFinca,
      if (idUsuario != null) 'id_usuario': idUsuario,
      if (rolEnFinca != null) 'rol_en_finca': rolEnFinca,
      if (fechaAsignacion != null) 'fecha_asignacion': fechaAsignacion,
      if (estado != null) 'estado': estado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AsignacionesFincaCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idAsignacion,
    Value<String>? idFinca,
    Value<String>? idUsuario,
    Value<String>? rolEnFinca,
    Value<DateTime>? fechaAsignacion,
    Value<String>? estado,
    Value<int>? rowid,
  }) {
    return AsignacionesFincaCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idAsignacion: idAsignacion ?? this.idAsignacion,
      idFinca: idFinca ?? this.idFinca,
      idUsuario: idUsuario ?? this.idUsuario,
      rolEnFinca: rolEnFinca ?? this.rolEnFinca,
      fechaAsignacion: fechaAsignacion ?? this.fechaAsignacion,
      estado: estado ?? this.estado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $AsignacionesFincaTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $AsignacionesFincaTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idAsignacion.present) {
      map['id_asignacion'] = Variable<String>(idAsignacion.value);
    }
    if (idFinca.present) {
      map['id_finca'] = Variable<String>(idFinca.value);
    }
    if (idUsuario.present) {
      map['id_usuario'] = Variable<String>(idUsuario.value);
    }
    if (rolEnFinca.present) {
      map['rol_en_finca'] = Variable<String>(rolEnFinca.value);
    }
    if (fechaAsignacion.present) {
      map['fecha_asignacion'] = Variable<DateTime>(fechaAsignacion.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AsignacionesFincaCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idAsignacion: $idAsignacion, ')
          ..write('idFinca: $idFinca, ')
          ..write('idUsuario: $idUsuario, ')
          ..write('rolEnFinca: $rolEnFinca, ')
          ..write('fechaAsignacion: $fechaAsignacion, ')
          ..write('estado: $estado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EventosReproductivosTable extends EventosReproductivos
    with TableInfo<$EventosReproductivosTable, EventoReproductivo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventosReproductivosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $EventosReproductivosTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $EventosReproductivosTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idEventoMeta = const VerificationMeta(
    'idEvento',
  );
  @override
  late final GeneratedColumn<String> idEvento = GeneratedColumn<String>(
    'id_evento',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idHembraMeta = const VerificationMeta(
    'idHembra',
  );
  @override
  late final GeneratedColumn<String> idHembra = GeneratedColumn<String>(
    'id_hembra',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES animales (id_animal)',
    ),
  );
  static const VerificationMeta _idFincaMeta = const VerificationMeta(
    'idFinca',
  );
  @override
  late final GeneratedColumn<String> idFinca = GeneratedColumn<String>(
    'id_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idUsuarioResponsableMeta =
      const VerificationMeta('idUsuarioResponsable');
  @override
  late final GeneratedColumn<String> idUsuarioResponsable =
      GeneratedColumn<String>(
        'id_usuario_responsable',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES usuarios (id_usuario)',
        ),
      );
  static const VerificationMeta _tipoEventoMeta = const VerificationMeta(
    'tipoEvento',
  );
  @override
  late final GeneratedColumn<String> tipoEvento = GeneratedColumn<String>(
    'tipo_evento',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaEventoMeta = const VerificationMeta(
    'fechaEvento',
  );
  @override
  late final GeneratedColumn<DateTime> fechaEvento = GeneratedColumn<DateTime>(
    'fecha_evento',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _precisionFechaMeta = const VerificationMeta(
    'precisionFecha',
  );
  @override
  late final GeneratedColumn<String> precisionFecha = GeneratedColumn<String>(
    'precision_fecha',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaProbablePartoMeta =
      const VerificationMeta('fechaProbableParto');
  @override
  late final GeneratedColumn<DateTime> fechaProbableParto =
      GeneratedColumn<DateTime>(
        'fecha_probable_parto',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idEvento,
    idHembra,
    idFinca,
    idUsuarioResponsable,
    tipoEvento,
    fechaEvento,
    precisionFecha,
    fechaProbableParto,
    observaciones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'eventos_reproductivos';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventoReproductivo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_evento')) {
      context.handle(
        _idEventoMeta,
        idEvento.isAcceptableOrUnknown(data['id_evento']!, _idEventoMeta),
      );
    } else if (isInserting) {
      context.missing(_idEventoMeta);
    }
    if (data.containsKey('id_hembra')) {
      context.handle(
        _idHembraMeta,
        idHembra.isAcceptableOrUnknown(data['id_hembra']!, _idHembraMeta),
      );
    } else if (isInserting) {
      context.missing(_idHembraMeta);
    }
    if (data.containsKey('id_finca')) {
      context.handle(
        _idFincaMeta,
        idFinca.isAcceptableOrUnknown(data['id_finca']!, _idFincaMeta),
      );
    } else if (isInserting) {
      context.missing(_idFincaMeta);
    }
    if (data.containsKey('id_usuario_responsable')) {
      context.handle(
        _idUsuarioResponsableMeta,
        idUsuarioResponsable.isAcceptableOrUnknown(
          data['id_usuario_responsable']!,
          _idUsuarioResponsableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioResponsableMeta);
    }
    if (data.containsKey('tipo_evento')) {
      context.handle(
        _tipoEventoMeta,
        tipoEvento.isAcceptableOrUnknown(data['tipo_evento']!, _tipoEventoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoEventoMeta);
    }
    if (data.containsKey('fecha_evento')) {
      context.handle(
        _fechaEventoMeta,
        fechaEvento.isAcceptableOrUnknown(
          data['fecha_evento']!,
          _fechaEventoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaEventoMeta);
    }
    if (data.containsKey('precision_fecha')) {
      context.handle(
        _precisionFechaMeta,
        precisionFecha.isAcceptableOrUnknown(
          data['precision_fecha']!,
          _precisionFechaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_precisionFechaMeta);
    }
    if (data.containsKey('fecha_probable_parto')) {
      context.handle(
        _fechaProbablePartoMeta,
        fechaProbableParto.isAcceptableOrUnknown(
          data['fecha_probable_parto']!,
          _fechaProbablePartoMeta,
        ),
      );
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idEvento};
  @override
  EventoReproductivo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventoReproductivo(
      idEvento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_evento'],
      )!,
      idHembra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_hembra'],
      )!,
      idFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca'],
      )!,
      idUsuarioResponsable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario_responsable'],
      )!,
      tipoEvento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_evento'],
      )!,
      fechaEvento: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_evento'],
      )!,
      precisionFecha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}precision_fecha'],
      )!,
      fechaProbableParto: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_probable_parto'],
      ),
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      fechaActualizacion: $EventosReproductivosTable
          .$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $EventosReproductivosTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $EventosReproductivosTable createAlias(String alias) {
    return $EventosReproductivosTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class EventosReproductivosCompanion
    extends UpdateCompanion<EventoReproductivo> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idEvento;
  final Value<String> idHembra;
  final Value<String> idFinca;
  final Value<String> idUsuarioResponsable;
  final Value<String> tipoEvento;
  final Value<DateTime> fechaEvento;
  final Value<String> precisionFecha;
  final Value<DateTime?> fechaProbableParto;
  final Value<String?> observaciones;
  final Value<int> rowid;
  const EventosReproductivosCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idEvento = const Value.absent(),
    this.idHembra = const Value.absent(),
    this.idFinca = const Value.absent(),
    this.idUsuarioResponsable = const Value.absent(),
    this.tipoEvento = const Value.absent(),
    this.fechaEvento = const Value.absent(),
    this.precisionFecha = const Value.absent(),
    this.fechaProbableParto = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventosReproductivosCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idEvento,
    required String idHembra,
    required String idFinca,
    required String idUsuarioResponsable,
    required String tipoEvento,
    required DateTime fechaEvento,
    required String precisionFecha,
    this.fechaProbableParto = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idEvento = Value(idEvento),
       idHembra = Value(idHembra),
       idFinca = Value(idFinca),
       idUsuarioResponsable = Value(idUsuarioResponsable),
       tipoEvento = Value(tipoEvento),
       fechaEvento = Value(fechaEvento),
       precisionFecha = Value(precisionFecha);
  static Insertable<EventoReproductivo> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idEvento,
    Expression<String>? idHembra,
    Expression<String>? idFinca,
    Expression<String>? idUsuarioResponsable,
    Expression<String>? tipoEvento,
    Expression<DateTime>? fechaEvento,
    Expression<String>? precisionFecha,
    Expression<DateTime>? fechaProbableParto,
    Expression<String>? observaciones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idEvento != null) 'id_evento': idEvento,
      if (idHembra != null) 'id_hembra': idHembra,
      if (idFinca != null) 'id_finca': idFinca,
      if (idUsuarioResponsable != null)
        'id_usuario_responsable': idUsuarioResponsable,
      if (tipoEvento != null) 'tipo_evento': tipoEvento,
      if (fechaEvento != null) 'fecha_evento': fechaEvento,
      if (precisionFecha != null) 'precision_fecha': precisionFecha,
      if (fechaProbableParto != null)
        'fecha_probable_parto': fechaProbableParto,
      if (observaciones != null) 'observaciones': observaciones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventosReproductivosCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idEvento,
    Value<String>? idHembra,
    Value<String>? idFinca,
    Value<String>? idUsuarioResponsable,
    Value<String>? tipoEvento,
    Value<DateTime>? fechaEvento,
    Value<String>? precisionFecha,
    Value<DateTime?>? fechaProbableParto,
    Value<String?>? observaciones,
    Value<int>? rowid,
  }) {
    return EventosReproductivosCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idEvento: idEvento ?? this.idEvento,
      idHembra: idHembra ?? this.idHembra,
      idFinca: idFinca ?? this.idFinca,
      idUsuarioResponsable: idUsuarioResponsable ?? this.idUsuarioResponsable,
      tipoEvento: tipoEvento ?? this.tipoEvento,
      fechaEvento: fechaEvento ?? this.fechaEvento,
      precisionFecha: precisionFecha ?? this.precisionFecha,
      fechaProbableParto: fechaProbableParto ?? this.fechaProbableParto,
      observaciones: observaciones ?? this.observaciones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $EventosReproductivosTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $EventosReproductivosTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idEvento.present) {
      map['id_evento'] = Variable<String>(idEvento.value);
    }
    if (idHembra.present) {
      map['id_hembra'] = Variable<String>(idHembra.value);
    }
    if (idFinca.present) {
      map['id_finca'] = Variable<String>(idFinca.value);
    }
    if (idUsuarioResponsable.present) {
      map['id_usuario_responsable'] = Variable<String>(
        idUsuarioResponsable.value,
      );
    }
    if (tipoEvento.present) {
      map['tipo_evento'] = Variable<String>(tipoEvento.value);
    }
    if (fechaEvento.present) {
      map['fecha_evento'] = Variable<DateTime>(fechaEvento.value);
    }
    if (precisionFecha.present) {
      map['precision_fecha'] = Variable<String>(precisionFecha.value);
    }
    if (fechaProbableParto.present) {
      map['fecha_probable_parto'] = Variable<DateTime>(
        fechaProbableParto.value,
      );
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventosReproductivosCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idEvento: $idEvento, ')
          ..write('idHembra: $idHembra, ')
          ..write('idFinca: $idFinca, ')
          ..write('idUsuarioResponsable: $idUsuarioResponsable, ')
          ..write('tipoEvento: $tipoEvento, ')
          ..write('fechaEvento: $fechaEvento, ')
          ..write('precisionFecha: $precisionFecha, ')
          ..write('fechaProbableParto: $fechaProbableParto, ')
          ..write('observaciones: $observaciones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnimalesTable extends Animales with TableInfo<$AnimalesTable, Animal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnimalesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion = GeneratedColumn<int>(
    'fecha_actualizacion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($AnimalesTable.$converterfechaActualizacion);
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($AnimalesTable.$converterfechaEliminacionn);
  static const VerificationMeta _idAnimalMeta = const VerificationMeta(
    'idAnimal',
  );
  @override
  late final GeneratedColumn<String> idAnimal = GeneratedColumn<String>(
    'id_animal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idFincaActualMeta = const VerificationMeta(
    'idFincaActual',
  );
  @override
  late final GeneratedColumn<String> idFincaActual = GeneratedColumn<String>(
    'id_finca_actual',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idPartoOrigenMeta = const VerificationMeta(
    'idPartoOrigen',
  );
  @override
  late final GeneratedColumn<String> idPartoOrigen = GeneratedColumn<String>(
    'id_parto_origen',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES eventos_reproductivos (id_evento)',
    ),
  );
  static const VerificationMeta _codigoInternoMeta = const VerificationMeta(
    'codigoInterno',
  );
  @override
  late final GeneratedColumn<String> codigoInterno = GeneratedColumn<String>(
    'codigo_interno',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _areteMeta = const VerificationMeta('arete');
  @override
  late final GeneratedColumn<String> arete = GeneratedColumn<String>(
    'arete',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sexoMeta = const VerificationMeta('sexo');
  @override
  late final GeneratedColumn<String> sexo = GeneratedColumn<String>(
    'sexo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaMeta = const VerificationMeta(
    'categoria',
  );
  @override
  late final GeneratedColumn<String> categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaNacimientoMeta = const VerificationMeta(
    'fechaNacimiento',
  );
  @override
  late final GeneratedColumn<DateTime> fechaNacimiento =
      GeneratedColumn<DateTime>(
        'fecha_nacimiento',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _precisionFechaNacimientoMeta =
      const VerificationMeta('precisionFechaNacimiento');
  @override
  late final GeneratedColumn<String> precisionFechaNacimiento =
      GeneratedColumn<String>(
        'precision_fecha_nacimiento',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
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
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'animales';
  @override
  VerificationContext validateIntegrity(
    Insertable<Animal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_animal')) {
      context.handle(
        _idAnimalMeta,
        idAnimal.isAcceptableOrUnknown(data['id_animal']!, _idAnimalMeta),
      );
    } else if (isInserting) {
      context.missing(_idAnimalMeta);
    }
    if (data.containsKey('id_finca_actual')) {
      context.handle(
        _idFincaActualMeta,
        idFincaActual.isAcceptableOrUnknown(
          data['id_finca_actual']!,
          _idFincaActualMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idFincaActualMeta);
    }
    if (data.containsKey('id_parto_origen')) {
      context.handle(
        _idPartoOrigenMeta,
        idPartoOrigen.isAcceptableOrUnknown(
          data['id_parto_origen']!,
          _idPartoOrigenMeta,
        ),
      );
    }
    if (data.containsKey('codigo_interno')) {
      context.handle(
        _codigoInternoMeta,
        codigoInterno.isAcceptableOrUnknown(
          data['codigo_interno']!,
          _codigoInternoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_codigoInternoMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    }
    if (data.containsKey('arete')) {
      context.handle(
        _areteMeta,
        arete.isAcceptableOrUnknown(data['arete']!, _areteMeta),
      );
    }
    if (data.containsKey('sexo')) {
      context.handle(
        _sexoMeta,
        sexo.isAcceptableOrUnknown(data['sexo']!, _sexoMeta),
      );
    } else if (isInserting) {
      context.missing(_sexoMeta);
    }
    if (data.containsKey('categoria')) {
      context.handle(
        _categoriaMeta,
        categoria.isAcceptableOrUnknown(data['categoria']!, _categoriaMeta),
      );
    } else if (isInserting) {
      context.missing(_categoriaMeta);
    }
    if (data.containsKey('fecha_nacimiento')) {
      context.handle(
        _fechaNacimientoMeta,
        fechaNacimiento.isAcceptableOrUnknown(
          data['fecha_nacimiento']!,
          _fechaNacimientoMeta,
        ),
      );
    }
    if (data.containsKey('precision_fecha_nacimiento')) {
      context.handle(
        _precisionFechaNacimientoMeta,
        precisionFechaNacimiento.isAcceptableOrUnknown(
          data['precision_fecha_nacimiento']!,
          _precisionFechaNacimientoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_precisionFechaNacimientoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAnimal};
  @override
  Animal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Animal(
      idAnimal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_animal'],
      )!,
      idFincaActual: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca_actual'],
      )!,
      idPartoOrigen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_parto_origen'],
      ),
      codigoInterno: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo_interno'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      ),
      arete: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arete'],
      ),
      sexo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sexo'],
      )!,
      categoria: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria'],
      )!,
      fechaNacimiento: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_nacimiento'],
      ),
      precisionFechaNacimiento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}precision_fecha_nacimiento'],
      )!,
      fechaActualizacion: $AnimalesTable.$converterfechaActualizacion.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_actualizacion'],
        )!,
      ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $AnimalesTable.$converterfechaEliminacionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_eliminacion'],
        ),
      ),
    );
  }

  @override
  $AnimalesTable createAlias(String alias) {
    return $AnimalesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class AnimalesCompanion extends UpdateCompanion<Animal> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idAnimal;
  final Value<String> idFincaActual;
  final Value<String?> idPartoOrigen;
  final Value<String> codigoInterno;
  final Value<String?> nombre;
  final Value<String?> arete;
  final Value<String> sexo;
  final Value<String> categoria;
  final Value<DateTime?> fechaNacimiento;
  final Value<String> precisionFechaNacimiento;
  final Value<int> rowid;
  const AnimalesCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idAnimal = const Value.absent(),
    this.idFincaActual = const Value.absent(),
    this.idPartoOrigen = const Value.absent(),
    this.codigoInterno = const Value.absent(),
    this.nombre = const Value.absent(),
    this.arete = const Value.absent(),
    this.sexo = const Value.absent(),
    this.categoria = const Value.absent(),
    this.fechaNacimiento = const Value.absent(),
    this.precisionFechaNacimiento = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnimalesCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idAnimal,
    required String idFincaActual,
    this.idPartoOrigen = const Value.absent(),
    required String codigoInterno,
    this.nombre = const Value.absent(),
    this.arete = const Value.absent(),
    required String sexo,
    required String categoria,
    this.fechaNacimiento = const Value.absent(),
    required String precisionFechaNacimiento,
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idAnimal = Value(idAnimal),
       idFincaActual = Value(idFincaActual),
       codigoInterno = Value(codigoInterno),
       sexo = Value(sexo),
       categoria = Value(categoria),
       precisionFechaNacimiento = Value(precisionFechaNacimiento);
  static Insertable<Animal> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idAnimal,
    Expression<String>? idFincaActual,
    Expression<String>? idPartoOrigen,
    Expression<String>? codigoInterno,
    Expression<String>? nombre,
    Expression<String>? arete,
    Expression<String>? sexo,
    Expression<String>? categoria,
    Expression<DateTime>? fechaNacimiento,
    Expression<String>? precisionFechaNacimiento,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idAnimal != null) 'id_animal': idAnimal,
      if (idFincaActual != null) 'id_finca_actual': idFincaActual,
      if (idPartoOrigen != null) 'id_parto_origen': idPartoOrigen,
      if (codigoInterno != null) 'codigo_interno': codigoInterno,
      if (nombre != null) 'nombre': nombre,
      if (arete != null) 'arete': arete,
      if (sexo != null) 'sexo': sexo,
      if (categoria != null) 'categoria': categoria,
      if (fechaNacimiento != null) 'fecha_nacimiento': fechaNacimiento,
      if (precisionFechaNacimiento != null)
        'precision_fecha_nacimiento': precisionFechaNacimiento,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnimalesCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idAnimal,
    Value<String>? idFincaActual,
    Value<String?>? idPartoOrigen,
    Value<String>? codigoInterno,
    Value<String?>? nombre,
    Value<String?>? arete,
    Value<String>? sexo,
    Value<String>? categoria,
    Value<DateTime?>? fechaNacimiento,
    Value<String>? precisionFechaNacimiento,
    Value<int>? rowid,
  }) {
    return AnimalesCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idAnimal: idAnimal ?? this.idAnimal,
      idFincaActual: idFincaActual ?? this.idFincaActual,
      idPartoOrigen: idPartoOrigen ?? this.idPartoOrigen,
      codigoInterno: codigoInterno ?? this.codigoInterno,
      nombre: nombre ?? this.nombre,
      arete: arete ?? this.arete,
      sexo: sexo ?? this.sexo,
      categoria: categoria ?? this.categoria,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      precisionFechaNacimiento:
          precisionFechaNacimiento ?? this.precisionFechaNacimiento,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $AnimalesTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $AnimalesTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idAnimal.present) {
      map['id_animal'] = Variable<String>(idAnimal.value);
    }
    if (idFincaActual.present) {
      map['id_finca_actual'] = Variable<String>(idFincaActual.value);
    }
    if (idPartoOrigen.present) {
      map['id_parto_origen'] = Variable<String>(idPartoOrigen.value);
    }
    if (codigoInterno.present) {
      map['codigo_interno'] = Variable<String>(codigoInterno.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (arete.present) {
      map['arete'] = Variable<String>(arete.value);
    }
    if (sexo.present) {
      map['sexo'] = Variable<String>(sexo.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(categoria.value);
    }
    if (fechaNacimiento.present) {
      map['fecha_nacimiento'] = Variable<DateTime>(fechaNacimiento.value);
    }
    if (precisionFechaNacimiento.present) {
      map['precision_fecha_nacimiento'] = Variable<String>(
        precisionFechaNacimiento.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnimalesCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idAnimal: $idAnimal, ')
          ..write('idFincaActual: $idFincaActual, ')
          ..write('idPartoOrigen: $idPartoOrigen, ')
          ..write('codigoInterno: $codigoInterno, ')
          ..write('nombre: $nombre, ')
          ..write('arete: $arete, ')
          ..write('sexo: $sexo, ')
          ..write('categoria: $categoria, ')
          ..write('fechaNacimiento: $fechaNacimiento, ')
          ..write('precisionFechaNacimiento: $precisionFechaNacimiento, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MovimientosInventarioTable extends MovimientosInventario
    with TableInfo<$MovimientosInventarioTable, MovimientoInventario> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MovimientosInventarioTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $MovimientosInventarioTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $MovimientosInventarioTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idMovimientoMeta = const VerificationMeta(
    'idMovimiento',
  );
  @override
  late final GeneratedColumn<String> idMovimiento = GeneratedColumn<String>(
    'id_movimiento',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idAnimalMeta = const VerificationMeta(
    'idAnimal',
  );
  @override
  late final GeneratedColumn<String> idAnimal = GeneratedColumn<String>(
    'id_animal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES animales (id_animal)',
    ),
  );
  static const VerificationMeta _idFincaOrigenMeta = const VerificationMeta(
    'idFincaOrigen',
  );
  @override
  late final GeneratedColumn<String> idFincaOrigen = GeneratedColumn<String>(
    'id_finca_origen',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idFincaDestinoMeta = const VerificationMeta(
    'idFincaDestino',
  );
  @override
  late final GeneratedColumn<String> idFincaDestino = GeneratedColumn<String>(
    'id_finca_destino',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idUsuarioResponsableMeta =
      const VerificationMeta('idUsuarioResponsable');
  @override
  late final GeneratedColumn<String> idUsuarioResponsable =
      GeneratedColumn<String>(
        'id_usuario_responsable',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES usuarios (id_usuario)',
        ),
      );
  static const VerificationMeta _tipoMovimientoMeta = const VerificationMeta(
    'tipoMovimiento',
  );
  @override
  late final GeneratedColumn<String> tipoMovimiento = GeneratedColumn<String>(
    'tipo_movimiento',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaMovimientoMeta = const VerificationMeta(
    'fechaMovimiento',
  );
  @override
  late final GeneratedColumn<DateTime> fechaMovimiento =
      GeneratedColumn<DateTime>(
        'fecha_movimiento',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idMovimiento,
    idAnimal,
    idFincaOrigen,
    idFincaDestino,
    idUsuarioResponsable,
    tipoMovimiento,
    fechaMovimiento,
    observaciones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'movimientos_inventario';
  @override
  VerificationContext validateIntegrity(
    Insertable<MovimientoInventario> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_movimiento')) {
      context.handle(
        _idMovimientoMeta,
        idMovimiento.isAcceptableOrUnknown(
          data['id_movimiento']!,
          _idMovimientoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idMovimientoMeta);
    }
    if (data.containsKey('id_animal')) {
      context.handle(
        _idAnimalMeta,
        idAnimal.isAcceptableOrUnknown(data['id_animal']!, _idAnimalMeta),
      );
    } else if (isInserting) {
      context.missing(_idAnimalMeta);
    }
    if (data.containsKey('id_finca_origen')) {
      context.handle(
        _idFincaOrigenMeta,
        idFincaOrigen.isAcceptableOrUnknown(
          data['id_finca_origen']!,
          _idFincaOrigenMeta,
        ),
      );
    }
    if (data.containsKey('id_finca_destino')) {
      context.handle(
        _idFincaDestinoMeta,
        idFincaDestino.isAcceptableOrUnknown(
          data['id_finca_destino']!,
          _idFincaDestinoMeta,
        ),
      );
    }
    if (data.containsKey('id_usuario_responsable')) {
      context.handle(
        _idUsuarioResponsableMeta,
        idUsuarioResponsable.isAcceptableOrUnknown(
          data['id_usuario_responsable']!,
          _idUsuarioResponsableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioResponsableMeta);
    }
    if (data.containsKey('tipo_movimiento')) {
      context.handle(
        _tipoMovimientoMeta,
        tipoMovimiento.isAcceptableOrUnknown(
          data['tipo_movimiento']!,
          _tipoMovimientoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tipoMovimientoMeta);
    }
    if (data.containsKey('fecha_movimiento')) {
      context.handle(
        _fechaMovimientoMeta,
        fechaMovimiento.isAcceptableOrUnknown(
          data['fecha_movimiento']!,
          _fechaMovimientoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaMovimientoMeta);
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idMovimiento};
  @override
  MovimientoInventario map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MovimientoInventario(
      idMovimiento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_movimiento'],
      )!,
      idAnimal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_animal'],
      )!,
      idFincaOrigen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca_origen'],
      ),
      idFincaDestino: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca_destino'],
      ),
      idUsuarioResponsable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario_responsable'],
      )!,
      tipoMovimiento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_movimiento'],
      )!,
      fechaMovimiento: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_movimiento'],
      )!,
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      fechaActualizacion: $MovimientosInventarioTable
          .$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $MovimientosInventarioTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $MovimientosInventarioTable createAlias(String alias) {
    return $MovimientosInventarioTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class MovimientosInventarioCompanion
    extends UpdateCompanion<MovimientoInventario> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idMovimiento;
  final Value<String> idAnimal;
  final Value<String?> idFincaOrigen;
  final Value<String?> idFincaDestino;
  final Value<String> idUsuarioResponsable;
  final Value<String> tipoMovimiento;
  final Value<DateTime> fechaMovimiento;
  final Value<String?> observaciones;
  final Value<int> rowid;
  const MovimientosInventarioCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idMovimiento = const Value.absent(),
    this.idAnimal = const Value.absent(),
    this.idFincaOrigen = const Value.absent(),
    this.idFincaDestino = const Value.absent(),
    this.idUsuarioResponsable = const Value.absent(),
    this.tipoMovimiento = const Value.absent(),
    this.fechaMovimiento = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MovimientosInventarioCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idMovimiento,
    required String idAnimal,
    this.idFincaOrigen = const Value.absent(),
    this.idFincaDestino = const Value.absent(),
    required String idUsuarioResponsable,
    required String tipoMovimiento,
    required DateTime fechaMovimiento,
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idMovimiento = Value(idMovimiento),
       idAnimal = Value(idAnimal),
       idUsuarioResponsable = Value(idUsuarioResponsable),
       tipoMovimiento = Value(tipoMovimiento),
       fechaMovimiento = Value(fechaMovimiento);
  static Insertable<MovimientoInventario> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idMovimiento,
    Expression<String>? idAnimal,
    Expression<String>? idFincaOrigen,
    Expression<String>? idFincaDestino,
    Expression<String>? idUsuarioResponsable,
    Expression<String>? tipoMovimiento,
    Expression<DateTime>? fechaMovimiento,
    Expression<String>? observaciones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idMovimiento != null) 'id_movimiento': idMovimiento,
      if (idAnimal != null) 'id_animal': idAnimal,
      if (idFincaOrigen != null) 'id_finca_origen': idFincaOrigen,
      if (idFincaDestino != null) 'id_finca_destino': idFincaDestino,
      if (idUsuarioResponsable != null)
        'id_usuario_responsable': idUsuarioResponsable,
      if (tipoMovimiento != null) 'tipo_movimiento': tipoMovimiento,
      if (fechaMovimiento != null) 'fecha_movimiento': fechaMovimiento,
      if (observaciones != null) 'observaciones': observaciones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MovimientosInventarioCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idMovimiento,
    Value<String>? idAnimal,
    Value<String?>? idFincaOrigen,
    Value<String?>? idFincaDestino,
    Value<String>? idUsuarioResponsable,
    Value<String>? tipoMovimiento,
    Value<DateTime>? fechaMovimiento,
    Value<String?>? observaciones,
    Value<int>? rowid,
  }) {
    return MovimientosInventarioCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idMovimiento: idMovimiento ?? this.idMovimiento,
      idAnimal: idAnimal ?? this.idAnimal,
      idFincaOrigen: idFincaOrigen ?? this.idFincaOrigen,
      idFincaDestino: idFincaDestino ?? this.idFincaDestino,
      idUsuarioResponsable: idUsuarioResponsable ?? this.idUsuarioResponsable,
      tipoMovimiento: tipoMovimiento ?? this.tipoMovimiento,
      fechaMovimiento: fechaMovimiento ?? this.fechaMovimiento,
      observaciones: observaciones ?? this.observaciones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $MovimientosInventarioTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $MovimientosInventarioTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idMovimiento.present) {
      map['id_movimiento'] = Variable<String>(idMovimiento.value);
    }
    if (idAnimal.present) {
      map['id_animal'] = Variable<String>(idAnimal.value);
    }
    if (idFincaOrigen.present) {
      map['id_finca_origen'] = Variable<String>(idFincaOrigen.value);
    }
    if (idFincaDestino.present) {
      map['id_finca_destino'] = Variable<String>(idFincaDestino.value);
    }
    if (idUsuarioResponsable.present) {
      map['id_usuario_responsable'] = Variable<String>(
        idUsuarioResponsable.value,
      );
    }
    if (tipoMovimiento.present) {
      map['tipo_movimiento'] = Variable<String>(tipoMovimiento.value);
    }
    if (fechaMovimiento.present) {
      map['fecha_movimiento'] = Variable<DateTime>(fechaMovimiento.value);
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MovimientosInventarioCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idMovimiento: $idMovimiento, ')
          ..write('idAnimal: $idAnimal, ')
          ..write('idFincaOrigen: $idFincaOrigen, ')
          ..write('idFincaDestino: $idFincaDestino, ')
          ..write('idUsuarioResponsable: $idUsuarioResponsable, ')
          ..write('tipoMovimiento: $tipoMovimiento, ')
          ..write('fechaMovimiento: $fechaMovimiento, ')
          ..write('observaciones: $observaciones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JornadasSanitariasTable extends JornadasSanitarias
    with TableInfo<$JornadasSanitariasTable, JornadaSanitaria> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JornadasSanitariasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $JornadasSanitariasTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $JornadasSanitariasTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idJornadaMeta = const VerificationMeta(
    'idJornada',
  );
  @override
  late final GeneratedColumn<String> idJornada = GeneratedColumn<String>(
    'id_jornada',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idFincaMeta = const VerificationMeta(
    'idFinca',
  );
  @override
  late final GeneratedColumn<String> idFinca = GeneratedColumn<String>(
    'id_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idUsuarioResponsableMeta =
      const VerificationMeta('idUsuarioResponsable');
  @override
  late final GeneratedColumn<String> idUsuarioResponsable =
      GeneratedColumn<String>(
        'id_usuario_responsable',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES usuarios (id_usuario)',
        ),
      );
  static const VerificationMeta _tipoAtencionMeta = const VerificationMeta(
    'tipoAtencion',
  );
  @override
  late final GeneratedColumn<String> tipoAtencion = GeneratedColumn<String>(
    'tipo_atencion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaJornadaMeta = const VerificationMeta(
    'fechaJornada',
  );
  @override
  late final GeneratedColumn<DateTime> fechaJornada = GeneratedColumn<DateTime>(
    'fecha_jornada',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  @override
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idJornada,
    idFinca,
    idUsuarioResponsable,
    tipoAtencion,
    fechaJornada,
    motivo,
    observaciones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jornadas_sanitarias';
  @override
  VerificationContext validateIntegrity(
    Insertable<JornadaSanitaria> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_jornada')) {
      context.handle(
        _idJornadaMeta,
        idJornada.isAcceptableOrUnknown(data['id_jornada']!, _idJornadaMeta),
      );
    } else if (isInserting) {
      context.missing(_idJornadaMeta);
    }
    if (data.containsKey('id_finca')) {
      context.handle(
        _idFincaMeta,
        idFinca.isAcceptableOrUnknown(data['id_finca']!, _idFincaMeta),
      );
    } else if (isInserting) {
      context.missing(_idFincaMeta);
    }
    if (data.containsKey('id_usuario_responsable')) {
      context.handle(
        _idUsuarioResponsableMeta,
        idUsuarioResponsable.isAcceptableOrUnknown(
          data['id_usuario_responsable']!,
          _idUsuarioResponsableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioResponsableMeta);
    }
    if (data.containsKey('tipo_atencion')) {
      context.handle(
        _tipoAtencionMeta,
        tipoAtencion.isAcceptableOrUnknown(
          data['tipo_atencion']!,
          _tipoAtencionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tipoAtencionMeta);
    }
    if (data.containsKey('fecha_jornada')) {
      context.handle(
        _fechaJornadaMeta,
        fechaJornada.isAcceptableOrUnknown(
          data['fecha_jornada']!,
          _fechaJornadaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaJornadaMeta);
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idJornada};
  @override
  JornadaSanitaria map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JornadaSanitaria(
      idJornada: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_jornada'],
      )!,
      idFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca'],
      )!,
      idUsuarioResponsable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario_responsable'],
      )!,
      tipoAtencion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_atencion'],
      )!,
      fechaJornada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_jornada'],
      )!,
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      ),
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      fechaActualizacion: $JornadasSanitariasTable.$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $JornadasSanitariasTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $JornadasSanitariasTable createAlias(String alias) {
    return $JornadasSanitariasTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class JornadasSanitariasCompanion extends UpdateCompanion<JornadaSanitaria> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idJornada;
  final Value<String> idFinca;
  final Value<String> idUsuarioResponsable;
  final Value<String> tipoAtencion;
  final Value<DateTime> fechaJornada;
  final Value<String?> motivo;
  final Value<String?> observaciones;
  final Value<int> rowid;
  const JornadasSanitariasCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idJornada = const Value.absent(),
    this.idFinca = const Value.absent(),
    this.idUsuarioResponsable = const Value.absent(),
    this.tipoAtencion = const Value.absent(),
    this.fechaJornada = const Value.absent(),
    this.motivo = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JornadasSanitariasCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idJornada,
    required String idFinca,
    required String idUsuarioResponsable,
    required String tipoAtencion,
    required DateTime fechaJornada,
    this.motivo = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idJornada = Value(idJornada),
       idFinca = Value(idFinca),
       idUsuarioResponsable = Value(idUsuarioResponsable),
       tipoAtencion = Value(tipoAtencion),
       fechaJornada = Value(fechaJornada);
  static Insertable<JornadaSanitaria> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idJornada,
    Expression<String>? idFinca,
    Expression<String>? idUsuarioResponsable,
    Expression<String>? tipoAtencion,
    Expression<DateTime>? fechaJornada,
    Expression<String>? motivo,
    Expression<String>? observaciones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idJornada != null) 'id_jornada': idJornada,
      if (idFinca != null) 'id_finca': idFinca,
      if (idUsuarioResponsable != null)
        'id_usuario_responsable': idUsuarioResponsable,
      if (tipoAtencion != null) 'tipo_atencion': tipoAtencion,
      if (fechaJornada != null) 'fecha_jornada': fechaJornada,
      if (motivo != null) 'motivo': motivo,
      if (observaciones != null) 'observaciones': observaciones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JornadasSanitariasCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idJornada,
    Value<String>? idFinca,
    Value<String>? idUsuarioResponsable,
    Value<String>? tipoAtencion,
    Value<DateTime>? fechaJornada,
    Value<String?>? motivo,
    Value<String?>? observaciones,
    Value<int>? rowid,
  }) {
    return JornadasSanitariasCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idJornada: idJornada ?? this.idJornada,
      idFinca: idFinca ?? this.idFinca,
      idUsuarioResponsable: idUsuarioResponsable ?? this.idUsuarioResponsable,
      tipoAtencion: tipoAtencion ?? this.tipoAtencion,
      fechaJornada: fechaJornada ?? this.fechaJornada,
      motivo: motivo ?? this.motivo,
      observaciones: observaciones ?? this.observaciones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $JornadasSanitariasTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $JornadasSanitariasTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idJornada.present) {
      map['id_jornada'] = Variable<String>(idJornada.value);
    }
    if (idFinca.present) {
      map['id_finca'] = Variable<String>(idFinca.value);
    }
    if (idUsuarioResponsable.present) {
      map['id_usuario_responsable'] = Variable<String>(
        idUsuarioResponsable.value,
      );
    }
    if (tipoAtencion.present) {
      map['tipo_atencion'] = Variable<String>(tipoAtencion.value);
    }
    if (fechaJornada.present) {
      map['fecha_jornada'] = Variable<DateTime>(fechaJornada.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JornadasSanitariasCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idJornada: $idJornada, ')
          ..write('idFinca: $idFinca, ')
          ..write('idUsuarioResponsable: $idUsuarioResponsable, ')
          ..write('tipoAtencion: $tipoAtencion, ')
          ..write('fechaJornada: $fechaJornada, ')
          ..write('motivo: $motivo, ')
          ..write('observaciones: $observaciones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AtencionesAnimalTable extends AtencionesAnimal
    with TableInfo<$AtencionesAnimalTable, AtencionAnimal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AtencionesAnimalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $AtencionesAnimalTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $AtencionesAnimalTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idAtencionMeta = const VerificationMeta(
    'idAtencion',
  );
  @override
  late final GeneratedColumn<String> idAtencion = GeneratedColumn<String>(
    'id_atencion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idJornadaMeta = const VerificationMeta(
    'idJornada',
  );
  @override
  late final GeneratedColumn<String> idJornada = GeneratedColumn<String>(
    'id_jornada',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES jornadas_sanitarias (id_jornada)',
    ),
  );
  static const VerificationMeta _idAnimalMeta = const VerificationMeta(
    'idAnimal',
  );
  @override
  late final GeneratedColumn<String> idAnimal = GeneratedColumn<String>(
    'id_animal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES animales (id_animal)',
    ),
  );
  static const VerificationMeta _estadoAtencionMeta = const VerificationMeta(
    'estadoAtencion',
  );
  @override
  late final GeneratedColumn<String> estadoAtencion = GeneratedColumn<String>(
    'estado_atencion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaRealizacionMeta = const VerificationMeta(
    'fechaRealizacion',
  );
  @override
  late final GeneratedColumn<DateTime> fechaRealizacion =
      GeneratedColumn<DateTime>(
        'fecha_realizacion',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _productoMeta = const VerificationMeta(
    'producto',
  );
  @override
  late final GeneratedColumn<String> producto = GeneratedColumn<String>(
    'producto',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _responsableAplicacionMeta =
      const VerificationMeta('responsableAplicacion');
  @override
  late final GeneratedColumn<String> responsableAplicacion =
      GeneratedColumn<String>(
        'responsable_aplicacion',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _fechaProximaIndicadaMeta =
      const VerificationMeta('fechaProximaIndicada');
  @override
  late final GeneratedColumn<DateTime> fechaProximaIndicada =
      GeneratedColumn<DateTime>(
        'fecha_proxima_indicada',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idAtencion,
    idJornada,
    idAnimal,
    estadoAtencion,
    fechaRealizacion,
    producto,
    responsableAplicacion,
    fechaProximaIndicada,
    observaciones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'atenciones_animal';
  @override
  VerificationContext validateIntegrity(
    Insertable<AtencionAnimal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_atencion')) {
      context.handle(
        _idAtencionMeta,
        idAtencion.isAcceptableOrUnknown(data['id_atencion']!, _idAtencionMeta),
      );
    } else if (isInserting) {
      context.missing(_idAtencionMeta);
    }
    if (data.containsKey('id_jornada')) {
      context.handle(
        _idJornadaMeta,
        idJornada.isAcceptableOrUnknown(data['id_jornada']!, _idJornadaMeta),
      );
    } else if (isInserting) {
      context.missing(_idJornadaMeta);
    }
    if (data.containsKey('id_animal')) {
      context.handle(
        _idAnimalMeta,
        idAnimal.isAcceptableOrUnknown(data['id_animal']!, _idAnimalMeta),
      );
    } else if (isInserting) {
      context.missing(_idAnimalMeta);
    }
    if (data.containsKey('estado_atencion')) {
      context.handle(
        _estadoAtencionMeta,
        estadoAtencion.isAcceptableOrUnknown(
          data['estado_atencion']!,
          _estadoAtencionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estadoAtencionMeta);
    }
    if (data.containsKey('fecha_realizacion')) {
      context.handle(
        _fechaRealizacionMeta,
        fechaRealizacion.isAcceptableOrUnknown(
          data['fecha_realizacion']!,
          _fechaRealizacionMeta,
        ),
      );
    }
    if (data.containsKey('producto')) {
      context.handle(
        _productoMeta,
        producto.isAcceptableOrUnknown(data['producto']!, _productoMeta),
      );
    }
    if (data.containsKey('responsable_aplicacion')) {
      context.handle(
        _responsableAplicacionMeta,
        responsableAplicacion.isAcceptableOrUnknown(
          data['responsable_aplicacion']!,
          _responsableAplicacionMeta,
        ),
      );
    }
    if (data.containsKey('fecha_proxima_indicada')) {
      context.handle(
        _fechaProximaIndicadaMeta,
        fechaProximaIndicada.isAcceptableOrUnknown(
          data['fecha_proxima_indicada']!,
          _fechaProximaIndicadaMeta,
        ),
      );
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAtencion};
  @override
  AtencionAnimal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AtencionAnimal(
      idAtencion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_atencion'],
      )!,
      idJornada: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_jornada'],
      )!,
      idAnimal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_animal'],
      )!,
      estadoAtencion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_atencion'],
      )!,
      fechaRealizacion: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_realizacion'],
      ),
      producto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}producto'],
      ),
      responsableAplicacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}responsable_aplicacion'],
      ),
      fechaProximaIndicada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_proxima_indicada'],
      ),
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      fechaActualizacion: $AtencionesAnimalTable.$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $AtencionesAnimalTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $AtencionesAnimalTable createAlias(String alias) {
    return $AtencionesAnimalTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class AtencionesAnimalCompanion extends UpdateCompanion<AtencionAnimal> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idAtencion;
  final Value<String> idJornada;
  final Value<String> idAnimal;
  final Value<String> estadoAtencion;
  final Value<DateTime?> fechaRealizacion;
  final Value<String?> producto;
  final Value<String?> responsableAplicacion;
  final Value<DateTime?> fechaProximaIndicada;
  final Value<String?> observaciones;
  final Value<int> rowid;
  const AtencionesAnimalCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idAtencion = const Value.absent(),
    this.idJornada = const Value.absent(),
    this.idAnimal = const Value.absent(),
    this.estadoAtencion = const Value.absent(),
    this.fechaRealizacion = const Value.absent(),
    this.producto = const Value.absent(),
    this.responsableAplicacion = const Value.absent(),
    this.fechaProximaIndicada = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AtencionesAnimalCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idAtencion,
    required String idJornada,
    required String idAnimal,
    required String estadoAtencion,
    this.fechaRealizacion = const Value.absent(),
    this.producto = const Value.absent(),
    this.responsableAplicacion = const Value.absent(),
    this.fechaProximaIndicada = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idAtencion = Value(idAtencion),
       idJornada = Value(idJornada),
       idAnimal = Value(idAnimal),
       estadoAtencion = Value(estadoAtencion);
  static Insertable<AtencionAnimal> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idAtencion,
    Expression<String>? idJornada,
    Expression<String>? idAnimal,
    Expression<String>? estadoAtencion,
    Expression<DateTime>? fechaRealizacion,
    Expression<String>? producto,
    Expression<String>? responsableAplicacion,
    Expression<DateTime>? fechaProximaIndicada,
    Expression<String>? observaciones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idAtencion != null) 'id_atencion': idAtencion,
      if (idJornada != null) 'id_jornada': idJornada,
      if (idAnimal != null) 'id_animal': idAnimal,
      if (estadoAtencion != null) 'estado_atencion': estadoAtencion,
      if (fechaRealizacion != null) 'fecha_realizacion': fechaRealizacion,
      if (producto != null) 'producto': producto,
      if (responsableAplicacion != null)
        'responsable_aplicacion': responsableAplicacion,
      if (fechaProximaIndicada != null)
        'fecha_proxima_indicada': fechaProximaIndicada,
      if (observaciones != null) 'observaciones': observaciones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AtencionesAnimalCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idAtencion,
    Value<String>? idJornada,
    Value<String>? idAnimal,
    Value<String>? estadoAtencion,
    Value<DateTime?>? fechaRealizacion,
    Value<String?>? producto,
    Value<String?>? responsableAplicacion,
    Value<DateTime?>? fechaProximaIndicada,
    Value<String?>? observaciones,
    Value<int>? rowid,
  }) {
    return AtencionesAnimalCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idAtencion: idAtencion ?? this.idAtencion,
      idJornada: idJornada ?? this.idJornada,
      idAnimal: idAnimal ?? this.idAnimal,
      estadoAtencion: estadoAtencion ?? this.estadoAtencion,
      fechaRealizacion: fechaRealizacion ?? this.fechaRealizacion,
      producto: producto ?? this.producto,
      responsableAplicacion:
          responsableAplicacion ?? this.responsableAplicacion,
      fechaProximaIndicada: fechaProximaIndicada ?? this.fechaProximaIndicada,
      observaciones: observaciones ?? this.observaciones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $AtencionesAnimalTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $AtencionesAnimalTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idAtencion.present) {
      map['id_atencion'] = Variable<String>(idAtencion.value);
    }
    if (idJornada.present) {
      map['id_jornada'] = Variable<String>(idJornada.value);
    }
    if (idAnimal.present) {
      map['id_animal'] = Variable<String>(idAnimal.value);
    }
    if (estadoAtencion.present) {
      map['estado_atencion'] = Variable<String>(estadoAtencion.value);
    }
    if (fechaRealizacion.present) {
      map['fecha_realizacion'] = Variable<DateTime>(fechaRealizacion.value);
    }
    if (producto.present) {
      map['producto'] = Variable<String>(producto.value);
    }
    if (responsableAplicacion.present) {
      map['responsable_aplicacion'] = Variable<String>(
        responsableAplicacion.value,
      );
    }
    if (fechaProximaIndicada.present) {
      map['fecha_proxima_indicada'] = Variable<DateTime>(
        fechaProximaIndicada.value,
      );
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AtencionesAnimalCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idAtencion: $idAtencion, ')
          ..write('idJornada: $idJornada, ')
          ..write('idAnimal: $idAnimal, ')
          ..write('estadoAtencion: $estadoAtencion, ')
          ..write('fechaRealizacion: $fechaRealizacion, ')
          ..write('producto: $producto, ')
          ..write('responsableAplicacion: $responsableAplicacion, ')
          ..write('fechaProximaIndicada: $fechaProximaIndicada, ')
          ..write('observaciones: $observaciones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrdenosTable extends Ordenos with TableInfo<$OrdenosTable, Ordeno> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrdenosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion = GeneratedColumn<int>(
    'fecha_actualizacion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($OrdenosTable.$converterfechaActualizacion);
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($OrdenosTable.$converterfechaEliminacionn);
  static const VerificationMeta _idOrdenoMeta = const VerificationMeta(
    'idOrdeno',
  );
  @override
  late final GeneratedColumn<String> idOrdeno = GeneratedColumn<String>(
    'id_ordeno',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idVacaMeta = const VerificationMeta('idVaca');
  @override
  late final GeneratedColumn<String> idVaca = GeneratedColumn<String>(
    'id_vaca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES animales (id_animal)',
    ),
  );
  static const VerificationMeta _idFincaMeta = const VerificationMeta(
    'idFinca',
  );
  @override
  late final GeneratedColumn<String> idFinca = GeneratedColumn<String>(
    'id_finca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fincas (id_finca)',
    ),
  );
  static const VerificationMeta _idUsuarioResponsableMeta =
      const VerificationMeta('idUsuarioResponsable');
  @override
  late final GeneratedColumn<String> idUsuarioResponsable =
      GeneratedColumn<String>(
        'id_usuario_responsable',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES usuarios (id_usuario)',
        ),
      );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _turnoMeta = const VerificationMeta('turno');
  @override
  late final GeneratedColumn<String> turno = GeneratedColumn<String>(
    'turno',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _litrosMeta = const VerificationMeta('litros');
  @override
  late final GeneratedColumn<double> litros = GeneratedColumn<double>(
    'litros',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('litros > 0'),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idOrdeno,
    idVaca,
    idFinca,
    idUsuarioResponsable,
    fecha,
    turno,
    litros,
    observaciones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ordenos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Ordeno> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_ordeno')) {
      context.handle(
        _idOrdenoMeta,
        idOrdeno.isAcceptableOrUnknown(data['id_ordeno']!, _idOrdenoMeta),
      );
    } else if (isInserting) {
      context.missing(_idOrdenoMeta);
    }
    if (data.containsKey('id_vaca')) {
      context.handle(
        _idVacaMeta,
        idVaca.isAcceptableOrUnknown(data['id_vaca']!, _idVacaMeta),
      );
    } else if (isInserting) {
      context.missing(_idVacaMeta);
    }
    if (data.containsKey('id_finca')) {
      context.handle(
        _idFincaMeta,
        idFinca.isAcceptableOrUnknown(data['id_finca']!, _idFincaMeta),
      );
    } else if (isInserting) {
      context.missing(_idFincaMeta);
    }
    if (data.containsKey('id_usuario_responsable')) {
      context.handle(
        _idUsuarioResponsableMeta,
        idUsuarioResponsable.isAcceptableOrUnknown(
          data['id_usuario_responsable']!,
          _idUsuarioResponsableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idUsuarioResponsableMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('turno')) {
      context.handle(
        _turnoMeta,
        turno.isAcceptableOrUnknown(data['turno']!, _turnoMeta),
      );
    } else if (isInserting) {
      context.missing(_turnoMeta);
    }
    if (data.containsKey('litros')) {
      context.handle(
        _litrosMeta,
        litros.isAcceptableOrUnknown(data['litros']!, _litrosMeta),
      );
    } else if (isInserting) {
      context.missing(_litrosMeta);
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idOrdeno};
  @override
  Ordeno map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Ordeno(
      idOrdeno: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_ordeno'],
      )!,
      idVaca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_vaca'],
      )!,
      idFinca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_finca'],
      )!,
      idUsuarioResponsable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_usuario_responsable'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      turno: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}turno'],
      )!,
      litros: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}litros'],
      )!,
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      fechaActualizacion: $OrdenosTable.$converterfechaActualizacion.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_actualizacion'],
        )!,
      ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $OrdenosTable.$converterfechaEliminacionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fecha_eliminacion'],
        ),
      ),
    );
  }

  @override
  $OrdenosTable createAlias(String alias) {
    return $OrdenosTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class OrdenosCompanion extends UpdateCompanion<Ordeno> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idOrdeno;
  final Value<String> idVaca;
  final Value<String> idFinca;
  final Value<String> idUsuarioResponsable;
  final Value<DateTime> fecha;
  final Value<String> turno;
  final Value<double> litros;
  final Value<String?> observaciones;
  final Value<int> rowid;
  const OrdenosCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idOrdeno = const Value.absent(),
    this.idVaca = const Value.absent(),
    this.idFinca = const Value.absent(),
    this.idUsuarioResponsable = const Value.absent(),
    this.fecha = const Value.absent(),
    this.turno = const Value.absent(),
    this.litros = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrdenosCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idOrdeno,
    required String idVaca,
    required String idFinca,
    required String idUsuarioResponsable,
    required DateTime fecha,
    required String turno,
    required double litros,
    this.observaciones = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idOrdeno = Value(idOrdeno),
       idVaca = Value(idVaca),
       idFinca = Value(idFinca),
       idUsuarioResponsable = Value(idUsuarioResponsable),
       fecha = Value(fecha),
       turno = Value(turno),
       litros = Value(litros);
  static Insertable<Ordeno> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idOrdeno,
    Expression<String>? idVaca,
    Expression<String>? idFinca,
    Expression<String>? idUsuarioResponsable,
    Expression<DateTime>? fecha,
    Expression<String>? turno,
    Expression<double>? litros,
    Expression<String>? observaciones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idOrdeno != null) 'id_ordeno': idOrdeno,
      if (idVaca != null) 'id_vaca': idVaca,
      if (idFinca != null) 'id_finca': idFinca,
      if (idUsuarioResponsable != null)
        'id_usuario_responsable': idUsuarioResponsable,
      if (fecha != null) 'fecha': fecha,
      if (turno != null) 'turno': turno,
      if (litros != null) 'litros': litros,
      if (observaciones != null) 'observaciones': observaciones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrdenosCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idOrdeno,
    Value<String>? idVaca,
    Value<String>? idFinca,
    Value<String>? idUsuarioResponsable,
    Value<DateTime>? fecha,
    Value<String>? turno,
    Value<double>? litros,
    Value<String?>? observaciones,
    Value<int>? rowid,
  }) {
    return OrdenosCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idOrdeno: idOrdeno ?? this.idOrdeno,
      idVaca: idVaca ?? this.idVaca,
      idFinca: idFinca ?? this.idFinca,
      idUsuarioResponsable: idUsuarioResponsable ?? this.idUsuarioResponsable,
      fecha: fecha ?? this.fecha,
      turno: turno ?? this.turno,
      litros: litros ?? this.litros,
      observaciones: observaciones ?? this.observaciones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $OrdenosTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $OrdenosTable.$converterfechaEliminacionn.toSql(fechaEliminacion.value),
      );
    }
    if (idOrdeno.present) {
      map['id_ordeno'] = Variable<String>(idOrdeno.value);
    }
    if (idVaca.present) {
      map['id_vaca'] = Variable<String>(idVaca.value);
    }
    if (idFinca.present) {
      map['id_finca'] = Variable<String>(idFinca.value);
    }
    if (idUsuarioResponsable.present) {
      map['id_usuario_responsable'] = Variable<String>(
        idUsuarioResponsable.value,
      );
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (turno.present) {
      map['turno'] = Variable<String>(turno.value);
    }
    if (litros.present) {
      map['litros'] = Variable<double>(litros.value);
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrdenosCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idOrdeno: $idOrdeno, ')
          ..write('idVaca: $idVaca, ')
          ..write('idFinca: $idFinca, ')
          ..write('idUsuarioResponsable: $idUsuarioResponsable, ')
          ..write('fecha: $fecha, ')
          ..write('turno: $turno, ')
          ..write('litros: $litros, ')
          ..write('observaciones: $observaciones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EvidenciasFotograficasTable extends EvidenciasFotograficas
    with TableInfo<$EvidenciasFotograficasTable, EvidenciaFotografica> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EvidenciasFotograficasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _estadoSyncMeta = const VerificationMeta(
    'estadoSync',
  );
  @override
  late final GeneratedColumn<String> estadoSync = GeneratedColumn<String>(
    'estado_sync',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "estado_sync IN ('pendiente', 'sincronizado', 'conError', 'enConflicto')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  fechaActualizacion =
      GeneratedColumn<int>(
        'fecha_actualizacion',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $EvidenciasFotograficasTable.$converterfechaActualizacion,
      );
  static const VerificationMeta _versionServidorMeta = const VerificationMeta(
    'versionServidor',
  );
  @override
  late final GeneratedColumn<int> versionServidor = GeneratedColumn<int>(
    'version_servidor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> fechaEliminacion =
      GeneratedColumn<int>(
        'fecha_eliminacion',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $EvidenciasFotograficasTable.$converterfechaEliminacionn,
      );
  static const VerificationMeta _idEvidenciaMeta = const VerificationMeta(
    'idEvidencia',
  );
  @override
  late final GeneratedColumn<String> idEvidencia = GeneratedColumn<String>(
    'id_evidencia',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idAnimalMeta = const VerificationMeta(
    'idAnimal',
  );
  @override
  late final GeneratedColumn<String> idAnimal = GeneratedColumn<String>(
    'id_animal',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES animales (id_animal)',
    ),
  );
  static const VerificationMeta _idAtencionMeta = const VerificationMeta(
    'idAtencion',
  );
  @override
  late final GeneratedColumn<String> idAtencion = GeneratedColumn<String>(
    'id_atencion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES atenciones_animal (id_atencion)',
    ),
  );
  static const VerificationMeta _fechaCapturaMeta = const VerificationMeta(
    'fechaCaptura',
  );
  @override
  late final GeneratedColumn<DateTime> fechaCaptura = GeneratedColumn<DateTime>(
    'fecha_captura',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  @override
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rutaLocalMeta = const VerificationMeta(
    'rutaLocal',
  );
  @override
  late final GeneratedColumn<String> rutaLocal = GeneratedColumn<String>(
    'ruta_local',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenciaRemotaMeta = const VerificationMeta(
    'referenciaRemota',
  );
  @override
  late final GeneratedColumn<String> referenciaRemota = GeneratedColumn<String>(
    'referencia_remota',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    estadoSync,
    fechaActualizacion,
    versionServidor,
    fechaEliminacion,
    idEvidencia,
    idAnimal,
    idAtencion,
    fechaCaptura,
    descripcion,
    rutaLocal,
    referenciaRemota,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'evidencias_fotograficas';
  @override
  VerificationContext validateIntegrity(
    Insertable<EvidenciaFotografica> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('estado_sync')) {
      context.handle(
        _estadoSyncMeta,
        estadoSync.isAcceptableOrUnknown(data['estado_sync']!, _estadoSyncMeta),
      );
    }
    if (data.containsKey('version_servidor')) {
      context.handle(
        _versionServidorMeta,
        versionServidor.isAcceptableOrUnknown(
          data['version_servidor']!,
          _versionServidorMeta,
        ),
      );
    }
    if (data.containsKey('id_evidencia')) {
      context.handle(
        _idEvidenciaMeta,
        idEvidencia.isAcceptableOrUnknown(
          data['id_evidencia']!,
          _idEvidenciaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idEvidenciaMeta);
    }
    if (data.containsKey('id_animal')) {
      context.handle(
        _idAnimalMeta,
        idAnimal.isAcceptableOrUnknown(data['id_animal']!, _idAnimalMeta),
      );
    }
    if (data.containsKey('id_atencion')) {
      context.handle(
        _idAtencionMeta,
        idAtencion.isAcceptableOrUnknown(data['id_atencion']!, _idAtencionMeta),
      );
    }
    if (data.containsKey('fecha_captura')) {
      context.handle(
        _fechaCapturaMeta,
        fechaCaptura.isAcceptableOrUnknown(
          data['fecha_captura']!,
          _fechaCapturaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaCapturaMeta);
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    }
    if (data.containsKey('ruta_local')) {
      context.handle(
        _rutaLocalMeta,
        rutaLocal.isAcceptableOrUnknown(data['ruta_local']!, _rutaLocalMeta),
      );
    }
    if (data.containsKey('referencia_remota')) {
      context.handle(
        _referenciaRemotaMeta,
        referenciaRemota.isAcceptableOrUnknown(
          data['referencia_remota']!,
          _referenciaRemotaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idEvidencia};
  @override
  EvidenciaFotografica map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EvidenciaFotografica(
      idEvidencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_evidencia'],
      )!,
      idAnimal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_animal'],
      ),
      idAtencion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_atencion'],
      ),
      fechaCaptura: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_captura'],
      )!,
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      ),
      rutaLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ruta_local'],
      ),
      referenciaRemota: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}referencia_remota'],
      ),
      fechaActualizacion: $EvidenciasFotograficasTable
          .$converterfechaActualizacion
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_actualizacion'],
            )!,
          ),
      estadoSync: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado_sync'],
      )!,
      versionServidor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_servidor'],
      ),
      fechaEliminacion: $EvidenciasFotograficasTable.$converterfechaEliminacionn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}fecha_eliminacion'],
            ),
          ),
    );
  }

  @override
  $EvidenciasFotograficasTable createAlias(String alias) {
    return $EvidenciasFotograficasTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfechaActualizacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime, int> $converterfechaEliminacion =
      const UtcTimestampConverter();
  static TypeConverter<DateTime?, int?> $converterfechaEliminacionn =
      NullAwareTypeConverter.wrap($converterfechaEliminacion);
}

class EvidenciasFotograficasCompanion
    extends UpdateCompanion<EvidenciaFotografica> {
  final Value<String> estadoSync;
  final Value<DateTime> fechaActualizacion;
  final Value<int?> versionServidor;
  final Value<DateTime?> fechaEliminacion;
  final Value<String> idEvidencia;
  final Value<String?> idAnimal;
  final Value<String?> idAtencion;
  final Value<DateTime> fechaCaptura;
  final Value<String?> descripcion;
  final Value<String?> rutaLocal;
  final Value<String?> referenciaRemota;
  final Value<int> rowid;
  const EvidenciasFotograficasCompanion({
    this.estadoSync = const Value.absent(),
    this.fechaActualizacion = const Value.absent(),
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    this.idEvidencia = const Value.absent(),
    this.idAnimal = const Value.absent(),
    this.idAtencion = const Value.absent(),
    this.fechaCaptura = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.rutaLocal = const Value.absent(),
    this.referenciaRemota = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EvidenciasFotograficasCompanion.insert({
    this.estadoSync = const Value.absent(),
    required DateTime fechaActualizacion,
    this.versionServidor = const Value.absent(),
    this.fechaEliminacion = const Value.absent(),
    required String idEvidencia,
    this.idAnimal = const Value.absent(),
    this.idAtencion = const Value.absent(),
    required DateTime fechaCaptura,
    this.descripcion = const Value.absent(),
    this.rutaLocal = const Value.absent(),
    this.referenciaRemota = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fechaActualizacion = Value(fechaActualizacion),
       idEvidencia = Value(idEvidencia),
       fechaCaptura = Value(fechaCaptura);
  static Insertable<EvidenciaFotografica> custom({
    Expression<String>? estadoSync,
    Expression<int>? fechaActualizacion,
    Expression<int>? versionServidor,
    Expression<int>? fechaEliminacion,
    Expression<String>? idEvidencia,
    Expression<String>? idAnimal,
    Expression<String>? idAtencion,
    Expression<DateTime>? fechaCaptura,
    Expression<String>? descripcion,
    Expression<String>? rutaLocal,
    Expression<String>? referenciaRemota,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (fechaActualizacion != null) 'fecha_actualizacion': fechaActualizacion,
      if (versionServidor != null) 'version_servidor': versionServidor,
      if (fechaEliminacion != null) 'fecha_eliminacion': fechaEliminacion,
      if (idEvidencia != null) 'id_evidencia': idEvidencia,
      if (idAnimal != null) 'id_animal': idAnimal,
      if (idAtencion != null) 'id_atencion': idAtencion,
      if (fechaCaptura != null) 'fecha_captura': fechaCaptura,
      if (descripcion != null) 'descripcion': descripcion,
      if (rutaLocal != null) 'ruta_local': rutaLocal,
      if (referenciaRemota != null) 'referencia_remota': referenciaRemota,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EvidenciasFotograficasCompanion copyWith({
    Value<String>? estadoSync,
    Value<DateTime>? fechaActualizacion,
    Value<int?>? versionServidor,
    Value<DateTime?>? fechaEliminacion,
    Value<String>? idEvidencia,
    Value<String?>? idAnimal,
    Value<String?>? idAtencion,
    Value<DateTime>? fechaCaptura,
    Value<String?>? descripcion,
    Value<String?>? rutaLocal,
    Value<String?>? referenciaRemota,
    Value<int>? rowid,
  }) {
    return EvidenciasFotograficasCompanion(
      estadoSync: estadoSync ?? this.estadoSync,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      versionServidor: versionServidor ?? this.versionServidor,
      fechaEliminacion: fechaEliminacion ?? this.fechaEliminacion,
      idEvidencia: idEvidencia ?? this.idEvidencia,
      idAnimal: idAnimal ?? this.idAnimal,
      idAtencion: idAtencion ?? this.idAtencion,
      fechaCaptura: fechaCaptura ?? this.fechaCaptura,
      descripcion: descripcion ?? this.descripcion,
      rutaLocal: rutaLocal ?? this.rutaLocal,
      referenciaRemota: referenciaRemota ?? this.referenciaRemota,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(estadoSync.value);
    }
    if (fechaActualizacion.present) {
      map['fecha_actualizacion'] = Variable<int>(
        $EvidenciasFotograficasTable.$converterfechaActualizacion.toSql(
          fechaActualizacion.value,
        ),
      );
    }
    if (versionServidor.present) {
      map['version_servidor'] = Variable<int>(versionServidor.value);
    }
    if (fechaEliminacion.present) {
      map['fecha_eliminacion'] = Variable<int>(
        $EvidenciasFotograficasTable.$converterfechaEliminacionn.toSql(
          fechaEliminacion.value,
        ),
      );
    }
    if (idEvidencia.present) {
      map['id_evidencia'] = Variable<String>(idEvidencia.value);
    }
    if (idAnimal.present) {
      map['id_animal'] = Variable<String>(idAnimal.value);
    }
    if (idAtencion.present) {
      map['id_atencion'] = Variable<String>(idAtencion.value);
    }
    if (fechaCaptura.present) {
      map['fecha_captura'] = Variable<DateTime>(fechaCaptura.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (rutaLocal.present) {
      map['ruta_local'] = Variable<String>(rutaLocal.value);
    }
    if (referenciaRemota.present) {
      map['referencia_remota'] = Variable<String>(referenciaRemota.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EvidenciasFotograficasCompanion(')
          ..write('estadoSync: $estadoSync, ')
          ..write('fechaActualizacion: $fechaActualizacion, ')
          ..write('versionServidor: $versionServidor, ')
          ..write('fechaEliminacion: $fechaEliminacion, ')
          ..write('idEvidencia: $idEvidencia, ')
          ..write('idAnimal: $idAnimal, ')
          ..write('idAtencion: $idAtencion, ')
          ..write('fechaCaptura: $fechaCaptura, ')
          ..write('descripcion: $descripcion, ')
          ..write('rutaLocal: $rutaLocal, ')
          ..write('referenciaRemota: $referenciaRemota, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BaseDeDatos extends GeneratedDatabase {
  _$BaseDeDatos(QueryExecutor e) : super(e);
  late final $FincasTable fincas = $FincasTable(this);
  late final $UsuariosTable usuarios = $UsuariosTable(this);
  late final $AsignacionesFincaTable asignacionesFinca =
      $AsignacionesFincaTable(this);
  late final $EventosReproductivosTable eventosReproductivos =
      $EventosReproductivosTable(this);
  late final $AnimalesTable animales = $AnimalesTable(this);
  late final $MovimientosInventarioTable movimientosInventario =
      $MovimientosInventarioTable(this);
  late final $JornadasSanitariasTable jornadasSanitarias =
      $JornadasSanitariasTable(this);
  late final $AtencionesAnimalTable atencionesAnimal = $AtencionesAnimalTable(
    this,
  );
  late final $OrdenosTable ordenos = $OrdenosTable(this);
  late final $EvidenciasFotograficasTable evidenciasFotograficas =
      $EvidenciasFotograficasTable(this);
  late final Index atencionAnimalRealizacion = Index(
    'atencion_animal_realizacion',
    'CREATE INDEX atencion_animal_realizacion ON atenciones_animal (id_animal, fecha_realizacion)',
  );
  late final Index atencionAnimalProxima = Index(
    'atencion_animal_proxima',
    'CREATE INDEX atencion_animal_proxima ON atenciones_animal (id_animal, fecha_proxima_indicada)',
  );
  late final Index ordenoVacaFecha = Index(
    'ordeno_vaca_fecha',
    'CREATE INDEX ordeno_vaca_fecha ON ordenos (id_vaca, fecha)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    fincas,
    usuarios,
    asignacionesFinca,
    eventosReproductivos,
    animales,
    movimientosInventario,
    jornadasSanitarias,
    atencionesAnimal,
    ordenos,
    evidenciasFotograficas,
    atencionAnimalRealizacion,
    atencionAnimalProxima,
    ordenoVacaFecha,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
