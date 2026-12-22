import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_ordenos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_fincas_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_usuarios_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_asignaciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_jornadas_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_eventos_reproductivos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_evidencias_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_movimientos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/datos_desarrollo.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/error_repositorio.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';

const _idFinca = '70000000-0000-4000-8000-000000000001';
const _idUsuario = '70000000-0000-4000-8000-000000000002';
const _idJornada = '70000000-0000-4000-8000-000000000003';
final _fechaRegistro = DateTime.utc(2026, 12, 9, 19);

void main() {
  late BaseDeDatos bd;
  late RepositorioAnimalesDrift animales;
  late RepositorioAtencionesDrift atenciones;

  setUp(() async {
    bd = BaseDeDatos(NativeDatabase.memory());
    animales = RepositorioAnimalesDrift(bd, ahora: () => _fechaRegistro);
    atenciones = RepositorioAtencionesDrift(bd);

    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: _idFinca,
            nombre: 'Finca de prueba',
            municipio: 'Tarija',
            fechaActualizacion: _fechaRegistro,
          ),
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: _idUsuario,
            nombre: 'Ana',
            apellido: 'Pérez',
            estado: 'activo',
            rolGeneral: 'ganadero',
            fechaActualizacion: _fechaRegistro,
          ),
        );
  });

  tearDown(() => bd.close());

  Future<String> inscribir(String codigo) async {
    final animal = await animales.registrarExistente(
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      codigoInterno: codigo,
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: DateTime.utc(2023, 1, 1),
    );
    return animal.idAnimal;
  }

  test('editar nacimiento comprueba ingreso y parto sin modificar la ficha al fallar', () async {
    final madre = await inscribir('MADRE-CONTROL');
    final parto = await RepositorioEventosReproductivosDrift(bd).crear(
      EventoReproductivo(
        idEvento: '',
        idHembra: madre,
        idFinca: _idFinca,
        idUsuarioResponsable: _idUsuario,
        tipoEvento: 'parto',
        fechaEvento: _fechaRegistro,
        precisionFecha: 'exacta',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    final cria = await animales.registrarIngreso(
      tipo: TipoIngresoAnimal.nacimiento,
      fechaIngreso: _fechaRegistro,
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      codigoInterno: 'CRIA-CONTROL',
      sexo: 'hembra',
      categoria: 'ternera',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: _fechaRegistro,
      idPartoOrigen: parto.idEvento,
    );
    cria.fechaNacimiento = _fechaRegistro.add(const Duration(days: 1));
    await expectLater(
      animales.actualizar(cria),
      throwsA(isA<ErrorRepositorio>()),
    );
    cria.fechaNacimiento = _fechaRegistro;
    cria.idPartoOrigen = 'inexistente';
    await expectLater(
      animales.actualizar(cria),
      throwsA(
        isA<ErrorRepositorio>().having(
          (e) => e.codigo,
          'código',
          CodigoErrorRepositorio.referenciaInexistente,
        ),
      ),
    );
    cria.idPartoOrigen = null;
    await expectLater(
      animales.actualizar(cria),
      throwsA(isA<ErrorRepositorio>()),
    );
    final guardada = (await animales.obtener(cria.idAnimal))!;
    expect(guardada.idPartoOrigen, parto.idEvento);
    expect(guardada.fechaNacimiento, _fechaRegistro);
    final existente = (await animales.obtener(madre))!;
    existente.fechaNacimiento = _fechaRegistro.add(const Duration(days: 1));
    await expectLater(
      animales.actualizar(existente),
      throwsA(isA<ErrorRepositorio>()),
    );
  });

  test('usuario asignado y atención con evidencia no se eliminan', () async {
    final animal = await inscribir('REF-1');
    final asignaciones = RepositorioAsignacionesDrift(bd);
    await asignaciones.crear(
      AsignacionFinca(
        idAsignacion: '',
        idFinca: _idFinca,
        idUsuario: _idUsuario,
        rolEnFinca: 'cuidador',
        fechaAsignacion: _fechaRegistro,
        estado: 'activo',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    await expectLater(
      RepositorioUsuariosDrift(bd).eliminar(_idUsuario),
      throwsA(isA<ErrorRepositorio>()),
    );
    await bd
        .into(bd.jornadasSanitarias)
        .insert(
          JornadasSanitariasCompanion.insert(
            idJornada: _idJornada,
            idFinca: _idFinca,
            idUsuarioResponsable: _idUsuario,
            tipoAtencion: 'vacuna',
            fechaJornada: _fechaRegistro,
            fechaActualizacion: _fechaRegistro,
          ),
        );
    final atencion = await atenciones.crear(
      AtencionAnimal(
        idAtencion: '',
        idJornada: _idJornada,
        idAnimal: animal,
        estadoAtencion: 'pendiente',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    final evidencias = RepositorioEvidenciasDrift(bd);
    final foto = await evidencias.crear(
      EvidenciaFotografica(
        idEvidencia: '',
        idAtencion: atencion.idAtencion,
        fechaCaptura: _fechaRegistro,
        rutaLocal: 'foto.jpg',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    await expectLater(
      atenciones.eliminar(atencion.idAtencion),
      throwsA(isA<ErrorRepositorio>()),
    );
    await evidencias.eliminar(foto.idEvidencia);
    await atenciones.eliminar(atencion.idAtencion);
    expect(await atenciones.obtener(atencion.idAtencion), isNull);
  });

  test('eliminar registros inexistentes produce errores de dominio', () async {
    final eliminadores = <Future<void> Function()>[
      () => RepositorioFincasDrift(bd).eliminar('ausente'),
      () => RepositorioUsuariosDrift(bd).eliminar('ausente'),
      () => RepositorioAsignacionesDrift(bd).eliminar('ausente'),
      () => RepositorioJornadasDrift(bd).eliminar('ausente'),
      () => atenciones.eliminar('ausente'),
      () => RepositorioOrdenosDrift(bd).eliminar('ausente'),
      () => RepositorioEventosReproductivosDrift(bd).eliminar('ausente'),
      () => RepositorioEvidenciasDrift(bd).eliminar('ausente'),
      () => RepositorioMovimientosDrift(bd).eliminar('ausente'),
    ];
    for (final eliminar in eliminadores) {
      await expectLater(
        eliminar(),
        throwsA(
          isA<ErrorRepositorio>().having(
            (error) => error.codigo,
            'código',
            CodigoErrorRepositorio.referenciaInexistente,
          ),
        ),
      );
    }
  });

  test(
    'traslado y anulación actualizan la finca de forma transaccional',
    () async {
      final id = await inscribir('TRAS-1');
      const destino = '70000000-0000-4000-8000-000000000020';
      await bd
          .into(bd.fincas)
          .insert(
            FincasCompanion.insert(
              idFinca: destino,
              nombre: 'Destino',
              municipio: 'Tarija',
              fechaActualizacion: _fechaRegistro,
            ),
          );
      final repo = RepositorioMovimientosDrift(bd);
      final traslado = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: destino,
        idUsuarioResponsable: _idUsuario,
        fechaMovimiento: _fechaRegistro.add(const Duration(seconds: 1)),
      );
      expect((await animales.obtener(id))!.idFincaActual, destino);
      expect(
        (await repo.actualizarObservaciones(
          traslado.idMovimiento,
          'Control',
        )).observaciones,
        'Control',
      );
      await repo.eliminar(traslado.idMovimiento);
      expect((await animales.obtener(id))!.idFincaActual, _idFinca);
      expect(await repo.obtener(traslado.idMovimiento), isNull);
      final inicial = (await repo.listar(idAnimal: id)).single;
      await repo.eliminar(inicial.idMovimiento);
      expect(await animales.obtener(id), isNull);
    },
  );

  test('corrige una baja y permite anularla', () async {
    final id = await inscribir('CORR-1');
    animales = RepositorioAnimalesDrift(
      bd,
      ahora: () => _fechaRegistro.add(const Duration(seconds: 2)),
    );
    await animales.registrarBaja(
      idAnimal: id,
      idUsuarioResponsable: _idUsuario,
      tipoMovimiento: 'venta',
      fechaMovimiento: _fechaRegistro.add(const Duration(seconds: 1)),
    );
    final repo = RepositorioMovimientosDrift(bd);
    final baja = (await repo.listar(idAnimal: id)).first;
    baja.tipoMovimiento = 'muerte';
    expect((await repo.corregir(baja)).tipoMovimiento, 'muerte');
    await repo.eliminar(baja.idMovimiento);
    expect(
      (await animales.listar(soloActivos: true)).map((a) => a.idAnimal),
      contains(id),
    );
  });

  test('datos de desarrollo explícitos e idempotentes', () async {
    await cargarDatosDesarrollo(bd);
    await cargarDatosDesarrollo(bd);
    final ejemplos = await (bd.select(
      bd.animales,
    )..where((a) => a.codigoInterno.equals('EJEMPLO-001'))).get();
    expect(ejemplos, hasLength(1));
    final movimientos = await (bd.select(
      bd.movimientosInventario,
    )..where((m) => m.idAnimal.equals(ejemplos.single.idAnimal))).get();
    expect(movimientos, hasLength(1));
  });

  test('CRUD de evidencias valida propietario y eliminación lógica', () async {
    final animal = await inscribir('FOTO-1');
    final repo = RepositorioEvidenciasDrift(bd);
    final evidencia = EvidenciaFotografica(
      idEvidencia: '',
      idAnimal: animal,
      fechaCaptura: _fechaRegistro,
      rutaLocal: 'foto.jpg',
      fechaActualizacion: _fechaRegistro,
    );
    final guardada = await repo.crear(evidencia);
    expect(await repo.listar(idAnimal: animal), hasLength(1));
    guardada.descripcion = 'Ficha';
    expect((await repo.actualizar(guardada)).descripcion, 'Ficha');
    guardada.idAtencion = 'inexistente';
    await expectLater(
      repo.actualizar(guardada),
      throwsA(isA<ErrorRepositorio>()),
    );
    await repo.eliminar(guardada.idEvidencia);
    expect(await repo.obtener(guardada.idEvidencia), isNull);
  });

  test('CRUD reproductivo protege el parto con crías', () async {
    final madre = await inscribir('REPRO-1');
    final repo = RepositorioEventosReproductivosDrift(bd);
    final fecha = _fechaRegistro;
    final evento = await repo.crear(
      EventoReproductivo(
        idEvento: '',
        idHembra: madre,
        idFinca: _idFinca,
        idUsuarioResponsable: _idUsuario,
        tipoEvento: 'parto',
        fechaEvento: fecha,
        precisionFecha: 'exacta',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    evento.observaciones = 'Sin complicaciones';
    expect((await repo.actualizar(evento)).observaciones, 'Sin complicaciones');
    expect(await repo.listar(idHembra: madre), hasLength(1));
    await animales.registrarIngreso(
      tipo: TipoIngresoAnimal.nacimiento,
      fechaIngreso: fecha,
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      codigoInterno: 'REPRO-2',
      sexo: 'hembra',
      categoria: 'ternera',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: fecha,
      idPartoOrigen: evento.idEvento,
    );
    await expectLater(
      repo.eliminar(evento.idEvento),
      throwsA(isA<ErrorRepositorio>()),
    );
    evento.tipoEvento = 'monta';
    await expectLater(
      repo.actualizar(evento),
      throwsA(isA<ErrorRepositorio>()),
    );
    expect((await repo.obtener(evento.idEvento))!.tipoEvento, 'parto');
  });

  test('CRUD de jornadas conserva sus atenciones', () async {
    final idAnimal = await inscribir('J-1');
    final repo = RepositorioJornadasDrift(bd);
    final jornada = await repo.crear(
      JornadaSanitaria(
        idJornada: '',
        idFinca: _idFinca,
        idUsuarioResponsable: _idUsuario,
        tipoAtencion: 'vacuna',
        fechaJornada: _fechaRegistro,
        fechaActualizacion: _fechaRegistro,
      ),
    );
    jornada.motivo = 'Control';
    expect((await repo.actualizar(jornada)).motivo, 'Control');
    expect(await repo.listar(idFinca: _idFinca), hasLength(1));
    final atencion = await atenciones.crear(
      AtencionAnimal(
        idAtencion: '',
        idJornada: jornada.idJornada,
        idAnimal: idAnimal,
        estadoAtencion: 'pendiente',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    await expectLater(
      repo.eliminar(jornada.idJornada),
      throwsA(isA<ErrorRepositorio>()),
    );
    await atenciones.eliminar(atencion.idAtencion);
    await repo.eliminar(jornada.idJornada);
    expect(await repo.obtener(jornada.idJornada), isNull);
  });

  test('CRUD de asignaciones valida referencias y libera la finca', () async {
    final repo = RepositorioAsignacionesDrift(bd);
    final fincas = RepositorioFincasDrift(bd);
    final nueva = AsignacionFinca(
      idAsignacion: '',
      idFinca: _idFinca,
      idUsuario: _idUsuario,
      rolEnFinca: 'cuidador',
      fechaAsignacion: _fechaRegistro,
      estado: 'activo',
      fechaActualizacion: _fechaRegistro,
    );
    final creada = await repo.crear(nueva);
    expect(await repo.listar(idFinca: _idFinca), hasLength(1));
    creada.rolEnFinca = 'encargado';
    expect((await repo.actualizar(creada)).rolEnFinca, 'encargado');
    await expectLater(
      fincas.eliminar(_idFinca),
      throwsA(isA<ErrorRepositorio>()),
    );
    await repo.eliminar(creada.idAsignacion);
    expect(await repo.obtener(creada.idAsignacion), isNull);
    await fincas.eliminar(_idFinca);
    nueva.idFinca = 'inexistente';
    await expectLater(repo.crear(nueva), throwsA(isA<ErrorRepositorio>()));
  });

  test(
    'fincas y usuarios se crean, actualizan y eliminan lógicamente',
    () async {
      final fincas = RepositorioFincasDrift(bd);
      final usuarios = RepositorioUsuariosDrift(bd);
      final finca = await fincas.crear(
        Finca(
          idFinca: '',
          nombre: 'Prado',
          municipio: 'San Lorenzo',
          fechaActualizacion: _fechaRegistro,
        ),
      );
      final usuario = await usuarios.crear(
        Usuario(
          idUsuario: '',
          nombre: 'Luis',
          apellido: 'Pérez',
          estado: 'activo',
          rolGeneral: 'productor',
          fechaActualizacion: _fechaRegistro,
        ),
      );
      finca.nombre = 'Prado Nuevo';
      usuario.nombre = 'Lucía';
      expect((await fincas.actualizar(finca)).nombre, 'Prado Nuevo');
      expect((await usuarios.actualizar(usuario)).nombre, 'Lucía');
      await fincas.eliminar(finca.idFinca);
      await usuarios.eliminar(usuario.idUsuario);
      expect(await fincas.obtener(finca.idFinca), isNull);
      expect(await usuarios.obtener(usuario.idUsuario), isNull);
      expect(
        (await bd.select(bd.fincas).get())
            .singleWhere((f) => f.idFinca == finca.idFinca)
            .fechaEliminacion,
        isNotNull,
      );
    },
  );

  test('no se elimina una finca con animales relacionados', () async {
    await inscribir('F-001');
    final fincas = RepositorioFincasDrift(bd);
    await expectLater(
      fincas.eliminar(_idFinca),
      throwsA(
        isA<ErrorRepositorio>().having(
          (e) => e.codigo,
          'código',
          CodigoErrorRepositorio.datosInvalidos,
        ),
      ),
    );
    expect(await fincas.obtener(_idFinca), isNotNull);
  });

  test('ingresos por compra y nacimiento y listado de activos', () async {
    final madre = await inscribir('MADRE');
    const idParto = '70000000-0000-4000-8000-000000000010';
    final fechaParto = DateTime.utc(2026, 12, 1);
    await bd
        .into(bd.eventosReproductivos)
        .insert(
          EventosReproductivosCompanion.insert(
            idEvento: idParto,
            idHembra: madre,
            idFinca: _idFinca,
            idUsuarioResponsable: _idUsuario,
            tipoEvento: 'parto',
            fechaEvento: fechaParto,
            precisionFecha: 'exacta',
            fechaActualizacion: _fechaRegistro,
          ),
        );
    Future<Animal> ingreso(
      TipoIngresoAnimal tipo,
      String codigo, {
      String? parto,
    }) => animales.registrarIngreso(
      tipo: tipo,
      fechaIngreso: fechaParto,
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      codigoInterno: codigo,
      sexo: 'hembra',
      categoria: 'ternera',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: fechaParto,
      idPartoOrigen: parto,
    );
    final cria = await ingreso(
      TipoIngresoAnimal.nacimiento,
      'CRIA',
      parto: idParto,
    );
    final comprada = await ingreso(TipoIngresoAnimal.compra, 'COMPRA');
    expect(cria.idPartoOrigen, idParto);
    final movimientos = await bd.select(bd.movimientosInventario).get();
    expect(
      movimientos
          .singleWhere((m) => m.idAnimal == cria.idAnimal)
          .tipoMovimiento,
      'nacimiento',
    );
    expect(
      movimientos
          .singleWhere((m) => m.idAnimal == comprada.idAnimal)
          .tipoMovimiento,
      'compra',
    );
    await expectLater(
      ingreso(TipoIngresoAnimal.nacimiento, 'SIN-PARTO'),
      throwsA(isA<ErrorRepositorio>()),
    );
    await animales.registrarBaja(
      idAnimal: comprada.idAnimal,
      idUsuarioResponsable: _idUsuario,
      tipoMovimiento: 'venta',
      fechaMovimiento: _fechaRegistro,
    );
    expect(
      (await animales.listar(soloActivos: true)).map((a) => a.idAnimal),
      isNot(contains(comprada.idAnimal)),
    );
    expect(await animales.obtener(comprada.idAnimal), isNotNull);
  });

  test('valida los litros y las fechas de atención', () async {
    final idAnimal = await inscribir('V-006');
    final ordenos = RepositorioOrdenosDrift(bd);
    final invalido = Ordeno(
      idOrdeno: '',
      idVaca: idAnimal,
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      fecha: _fechaRegistro,
      turno: 'mañana',
      litros: 0,
      fechaActualizacion: _fechaRegistro,
    );
    await expectLater(
      ordenos.crear(invalido),
      throwsA(
        isA<ErrorRepositorio>().having(
          (e) => e.codigo,
          'código',
          CodigoErrorRepositorio.datosInvalidos,
        ),
      ),
    );
    final atencion = AtencionAnimal(
      idAtencion: '',
      idJornada: _idJornada,
      idAnimal: idAnimal,
      estadoAtencion: 'realizada',
      fechaRealizacion: _fechaRegistro,
      fechaProximaIndicada: _fechaRegistro.subtract(const Duration(days: 1)),
      fechaActualizacion: _fechaRegistro,
    );
    await expectLater(
      atenciones.crear(atencion),
      throwsA(
        isA<ErrorRepositorio>().having(
          (e) => e.codigo,
          'código',
          CodigoErrorRepositorio.datosInvalidos,
        ),
      ),
    );
  });

  test('gestiona ordeños y conserva la eliminación lógica', () async {
    final idAnimal = await inscribir('V-005');
    final repositorio = RepositorioOrdenosDrift(bd);
    final creado = await repositorio.crear(
      Ordeno(
        idOrdeno: '',
        idVaca: idAnimal,
        idFinca: _idFinca,
        idUsuarioResponsable: _idUsuario,
        fecha: _fechaRegistro,
        turno: 'mañana',
        litros: 5,
        fechaActualizacion: _fechaRegistro,
      ),
    );
    creado.litros = 7;
    expect((await repositorio.actualizar(creado)).litros, 7);
    expect(await repositorio.listar(idAnimal: idAnimal), hasLength(1));
    await repositorio.eliminar(creado.idOrdeno);
    expect(await repositorio.obtener(creado.idOrdeno), isNull);
    expect(
      (await bd.select(bd.ordenos).getSingle()).fechaEliminacion,
      isNotNull,
    );
  });

  test('crea, edita y elimina lógicamente una atención', () async {
    final idAnimal = await inscribir('V-004');
    await bd
        .into(bd.jornadasSanitarias)
        .insert(
          JornadasSanitariasCompanion.insert(
            idJornada: _idJornada,
            idFinca: _idFinca,
            idUsuarioResponsable: _idUsuario,
            tipoAtencion: 'vacunación',
            fechaJornada: _fechaRegistro,
            fechaActualizacion: _fechaRegistro,
          ),
        );
    final creada = await atenciones.crear(
      AtencionAnimal(
        idAtencion: '',
        idJornada: _idJornada,
        idAnimal: idAnimal,
        estadoAtencion: 'pendiente',
        fechaActualizacion: _fechaRegistro,
      ),
    );
    creada.producto = 'Vacuna';
    final editada = await atenciones.actualizar(creada);
    expect(editada.producto, 'Vacuna');
    expect(editada.estadoSync, 'pendiente');
    await atenciones.eliminar(creada.idAtencion);
    expect(await atenciones.obtener(creada.idAtencion), isNull);
    expect(await atenciones.listarPorAnimal(idAnimal), isEmpty);
    final conservada = await bd.select(bd.atencionesAnimal).getSingle();
    expect(conservada.fechaEliminacion, isNotNull);
    expect(conservada.estadoSync, 'pendiente');
  });

  test('busca, actualiza y registra la baja conservando la ficha', () async {
    final id = await inscribir('V-003');
    final animal = (await animales.obtener(id))!;
    animal.nombre = 'Estrella';
    animal.arete = 'A-17';
    await animales.actualizar(animal);
    expect((await animales.listar(busqueda: 'Estrella')).single.idAnimal, id);
    expect((await animales.listar(busqueda: 'A-17')).single.idAnimal, id);
    animales = RepositorioAnimalesDrift(
      bd,
      ahora: () => _fechaRegistro.add(const Duration(seconds: 1)),
    );
    await animales.registrarBaja(
      idAnimal: id,
      idUsuarioResponsable: _idUsuario,
      tipoMovimiento: 'venta',
      fechaMovimiento: _fechaRegistro.add(const Duration(seconds: 1)),
    );
    expect(await animales.obtener(id), isNotNull);
    final movimientos = await bd.select(bd.movimientosInventario).get();
    expect(movimientos.where((m) => m.tipoMovimiento == 'venta'), hasLength(1));
    await expectLater(
      animales.registrarBaja(
        idAnimal: id,
        idUsuarioResponsable: _idUsuario,
        tipoMovimiento: 'muerte',
        fechaMovimiento: _fechaRegistro,
      ),
      throwsA(isA<ErrorRepositorio>()),
    );
  });

  test(
    'registra la ficha y su alta inicial con la fecha de incorporación',
    () async {
      final idAnimal = await inscribir('V-001');
      final animal = await bd.select(bd.animales).getSingle();
      final movimiento = await bd.select(bd.movimientosInventario).getSingle();

      expect(animal.idAnimal, idAnimal);
      expect(animal.estadoSync, 'pendiente');
      expect(movimiento.idAnimal, idAnimal);
      expect(movimiento.tipoMovimiento, 'altaInicial');
      expect(movimiento.fechaMovimiento, _fechaRegistro);
      expect(movimiento.estadoSync, 'pendiente');
      expect(movimiento.idFincaOrigen, isNull);
      expect(movimiento.idFincaDestino, _idFinca);
      expect(movimiento.idUsuarioResponsable, _idUsuario);

      await expectLater(
        inscribir(' V-001 '),
        throwsA(
          isA<ErrorRepositorio>().having(
            (error) => error.codigo,
            'código',
            CodigoErrorRepositorio.codigoInternoDuplicado,
          ),
        ),
      );
      expect(await bd.select(bd.movimientosInventario).get(), hasLength(1));
    },
  );

  test('revierte la ficha cuando falla el movimiento inicial', () async {
    await bd.customStatement('''
      CREATE TEMP TRIGGER rechazar_movimiento
      BEFORE INSERT ON movimientos_inventario
      BEGIN
        SELECT RAISE(ABORT, 'Error de prueba');
      END
    ''');

    await expectLater(
      inscribir('V-002'),
      throwsA(
        isA<ErrorRepositorio>().having(
          (error) => error.codigo,
          'código',
          CodigoErrorRepositorio.persistencia,
        ),
      ),
    );
    expect(await bd.select(bd.animales).get(), isEmpty);
    expect(await bd.select(bd.movimientosInventario).get(), isEmpty);
  });

  test('separa historial y pendientes por su propia fecha', () async {
    final idAnimal = await inscribir('V-001');
    final idOtroAnimal = await inscribir('V-002');
    await bd
        .into(bd.jornadasSanitarias)
        .insert(
          JornadasSanitariasCompanion.insert(
            idJornada: _idJornada,
            idFinca: _idFinca,
            idUsuarioResponsable: _idUsuario,
            tipoAtencion: 'vacunación',
            fechaJornada: _fechaRegistro,
            fechaActualizacion: _fechaRegistro,
          ),
        );
    final fechaEnRango = DateTime.parse('2026-12-09T10:00:00-04:00');
    final fechaFuera = DateTime.utc(2026, 12, 15, 14);
    final idRealizada = '70000000-0000-4000-8000-000000000004';
    final idPendiente = '70000000-0000-4000-8000-000000000005';
    final idSinFecha = '70000000-0000-4000-8000-000000000006';

    Future<void> agregar(
      String id, {
      String? propietario,
      DateTime? realizacion,
      DateTime? proxima,
      bool eliminada = false,
    }) async {
      await bd
          .into(bd.atencionesAnimal)
          .insert(
            AtencionesAnimalCompanion.insert(
              idAtencion: id,
              idJornada: _idJornada,
              idAnimal: propietario ?? idAnimal,
              estadoAtencion: realizacion == null ? 'pendiente' : 'realizada',
              fechaRealizacion: Value(realizacion),
              fechaProximaIndicada: Value(proxima),
              fechaActualizacion: _fechaRegistro,
              fechaEliminacion: Value(eliminada ? _fechaRegistro : null),
            ),
          );
    }

    await agregar(idRealizada, realizacion: fechaEnRango, proxima: fechaFuera);
    await agregar(idPendiente, proxima: fechaEnRango);
    await agregar(idSinFecha);
    await agregar(
      '70000000-0000-4000-8000-000000000007',
      realizacion: fechaFuera,
      proxima: fechaEnRango,
    );
    await agregar(
      '70000000-0000-4000-8000-000000000008',
      propietario: idOtroAnimal,
      proxima: fechaEnRango,
    );
    await agregar(
      '70000000-0000-4000-8000-000000000009',
      proxima: fechaEnRango,
      eliminada: true,
    );

    final realizadas = await atenciones.listarRealizadas(
      idAnimal: idAnimal,
      desde: fechaEnRango,
      hasta: fechaEnRango,
    );
    final pendientesFiltradas = await atenciones.listarPendientes(
      idAnimal: idAnimal,
      desde: fechaEnRango,
      hasta: fechaEnRango,
    );
    final pendientes = await atenciones.listarPendientes(idAnimal: idAnimal);
    final todas = await atenciones.listarPorAnimal(idAnimal);

    expect(realizadas.map((fila) => fila.idAtencion), [idRealizada]);
    expect(pendientesFiltradas.map((fila) => fila.idAtencion), [idPendiente]);
    expect(pendientes.map((fila) => fila.idAtencion), [
      idPendiente,
      idSinFecha,
    ]);
    expect(todas.map((fila) => fila.idAtencion), contains(idSinFecha));
    expect(todas, hasLength(4));
  });
}
