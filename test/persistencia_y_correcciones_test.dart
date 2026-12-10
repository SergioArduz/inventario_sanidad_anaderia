import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_movimientos_drift.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/error_repositorio.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_asignaciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_fincas_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_usuarios_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_jornadas_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_ordenos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_eventos_reproductivos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_evidencias_drift.dart';

const fincaA = '30000000-0000-4000-8000-000000000001';
const fincaB = '30000000-0000-4000-8000-000000000002';
const fincaC = '30000000-0000-4000-8000-000000000003';
const usuario = '30000000-0000-4000-8000-000000000004';
final fecha = DateTime.utc(2025, 1, 1);

Future<void> preparar(BaseDeDatos bd) async {
  for (final id in [fincaA, fincaB, fincaC]) {
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: id,
            nombre: id,
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
  }
  await bd
      .into(bd.usuarios)
      .insert(
        UsuariosCompanion.insert(
          idUsuario: usuario,
          nombre: 'Ana',
          apellido: 'Pérez',
          estado: 'activo',
          rolGeneral: 'productor',
          fechaActualizacion: fecha,
        ),
      );
}

Future<String> crearAnimal(BaseDeDatos bd) async {
  final repo = RepositorioAnimalesDrift(bd, ahora: () => fecha);
  return (await repo.registrarExistente(
    idFinca: fincaA,
    idUsuarioResponsable: usuario,
    codigoInterno: 'T-001',
    sexo: 'hembra',
    categoria: 'vaca',
    precisionFechaNacimiento: 'exacta',
    fechaNacimiento: DateTime.utc(2020),
  )).idAnimal;
}

void main() {
  test('archivo conserva registros, relaciones, estado y claves foráneas al reabrir', () async {
    final dir = await Directory.systemTemp.createTemp(
      'ganaderia_persistencia_',
    );
    final archivo = File(
      '${dir.path}${Platform.pathSeparator}inventario.sqlite',
    );
    BaseDeDatos? bd;
    try {
      bd = BaseDeDatos(NativeDatabase(archivo));
      await preparar(bd);
      final id = await crearAnimal(bd);
      final repo = RepositorioMovimientosDrift(bd);
      final movimiento = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 1)),
      );
      await bd.close();
      bd = null;
      expect(await archivo.exists(), isTrue);
      bd = BaseDeDatos(NativeDatabase(archivo));
      final animal = await RepositorioAnimalesDrift(bd).obtener(id);
      final historial = await RepositorioMovimientosDrift(bd)
          .listar(idAnimal: id);
      expect(animal!.idFincaActual, fincaB);
      expect(animal.estadoSync, 'pendiente');
      expect(historial, hasLength(2));
      final traslado = historial.singleWhere(
        (m) => m.idMovimiento == movimiento.idMovimiento,
      );
      expect(traslado.idFincaOrigen, fincaA);
      expect(traslado.idFincaDestino, fincaB);
      expect(traslado.idUsuarioResponsable, usuario);
      expect(
        (await bd.customSelect('PRAGMA foreign_keys').getSingle())
            .data
            .values
            .single,
        1,
      );
      expect(await bd.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await bd?.close();
      await dir.delete(recursive: true);
    }
  });

  group('corrección de movimientos', () {
    late BaseDeDatos bd;
    late RepositorioMovimientosDrift repo;
    late String id;
    setUp(() async {
      bd = BaseDeDatos(NativeDatabase.memory());
      await preparar(bd);
      id = await crearAnimal(bd);
      repo = RepositorioMovimientosDrift(bd);
    });
    tearDown(() => bd.close());

    test(
      'una evidencia de atención impide una baja anterior a su captura',
      () async {
        final jornada = await RepositorioJornadasDrift(bd).crear(
          JornadaSanitaria(
            idJornada: '',
            idFinca: fincaA,
            idUsuarioResponsable: usuario,
            tipoAtencion: 'vacuna',
            fechaJornada: fecha.add(const Duration(days: 1)),
            fechaActualizacion: fecha,
          ),
        );
        final atencion = await RepositorioAtencionesDrift(bd).crear(
          AtencionAnimal(
            idAtencion: '',
            idJornada: jornada.idJornada,
            idAnimal: id,
            estadoAtencion: 'realizada',
            fechaRealizacion: fecha.add(const Duration(days: 1)),
            fechaActualizacion: fecha,
          ),
        );
        await RepositorioEvidenciasDrift(bd).crear(
          EvidenciaFotografica(
            idEvidencia: '',
            idAtencion: atencion.idAtencion,
            rutaLocal: 'foto.jpg',
            fechaCaptura: fecha.add(const Duration(days: 3)),
            fechaActualizacion: fecha,
          ),
        );
        final animales = RepositorioAnimalesDrift(
          bd,
          ahora: () => fecha.add(const Duration(days: 4)),
        );
        await expectLater(
          animales.registrarBaja(
            idAnimal: id,
            idUsuarioResponsable: usuario,
            tipoMovimiento: 'venta',
            fechaMovimiento: fecha.add(const Duration(days: 2)),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(await repo.listar(idAnimal: id), hasLength(1));
      },
    );

    test(
      'rechaza actividades anteriores al alta digital y posteriores a la baja',
      () async {
        final ordenos = RepositorioOrdenosDrift(bd);
        final ordeno = Ordeno(
          idOrdeno: '',
          idVaca: id,
          idFinca: fincaA,
          idUsuarioResponsable: usuario,
          fecha: fecha.subtract(const Duration(days: 1)),
          turno: 'mañana',
          litros: 2,
          fechaActualizacion: fecha,
        );
        await expectLater(
          ordenos.crear(ordeno),
          throwsA(isA<ErrorRepositorio>()),
        );
        final anterior = fecha.subtract(const Duration(days: 1));
        final jornadas = RepositorioJornadasDrift(bd);
        final jornada = await jornadas.crear(
          JornadaSanitaria(
            idJornada: '',
            idFinca: fincaA,
            idUsuarioResponsable: usuario,
            tipoAtencion: 'vacuna',
            fechaJornada: anterior,
            fechaActualizacion: fecha,
          ),
        );
        await expectLater(
          RepositorioAtencionesDrift(bd).crear(
            AtencionAnimal(
              idAtencion: '',
              idJornada: jornada.idJornada,
              idAnimal: id,
              estadoAtencion: 'pendiente',
              fechaActualizacion: fecha,
            ),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        await expectLater(
          RepositorioEventosReproductivosDrift(bd).crear(
            EventoReproductivo(
              idEvento: '',
              idHembra: id,
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              tipoEvento: 'celo',
              fechaEvento: anterior,
              precisionFecha: 'exacta',
              fechaActualizacion: fecha,
            ),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        final evidencias = RepositorioEvidenciasDrift(bd);
        final foto = EvidenciaFotografica(
          idEvidencia: '',
          idAnimal: id,
          fechaCaptura: fecha.subtract(const Duration(days: 1)),
          rutaLocal: 'foto.jpg',
          fechaActualizacion: fecha,
        );
        await expectLater(
          evidencias.crear(foto),
          throwsA(isA<ErrorRepositorio>()),
        );
        foto.fechaCaptura = fecha.add(const Duration(days: 1));
        final guardada = await evidencias.crear(foto);
        guardada.fechaCaptura = fecha.subtract(const Duration(days: 1));
        await expectLater(
          evidencias.actualizar(guardada),
          throwsA(isA<ErrorRepositorio>()),
        );
        final animales = RepositorioAnimalesDrift(
          bd,
          ahora: () => fecha.add(const Duration(days: 5)),
        );
        await expectLater(
          animales.registrarBaja(
            idAnimal: id,
            idUsuarioResponsable: usuario,
            tipoMovimiento: 'venta',
            fechaMovimiento: fecha.add(const Duration(hours: 1)),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(await repo.listar(idAnimal: id), hasLength(1));
        await animales.registrarBaja(
          idAnimal: id,
          idUsuarioResponsable: usuario,
          tipoMovimiento: 'venta',
          fechaMovimiento: fecha.add(const Duration(days: 2)),
        );
        ordeno.fecha = fecha.add(const Duration(days: 3));
        await expectLater(
          ordenos.crear(ordeno),
          throwsA(isA<ErrorRepositorio>()),
        );
        foto.fechaCaptura = fecha.add(const Duration(days: 3));
        await expectLater(
          evidencias.crear(foto),
          throwsA(isA<ErrorRepositorio>()),
        );
      },
    );

    test('corrige y anula empates heredados sin inventar un orden', () async {
      await bd
          .into(bd.movimientosInventario)
          .insert(
            MovimientosInventarioCompanion.insert(
              idMovimiento: 'empate-corregir',
              idAnimal: id,
              idFincaOrigen: const Value(fincaA),
              idFincaDestino: const Value(fincaB),
              idUsuarioResponsable: usuario,
              tipoMovimiento: 'traslado',
              fechaMovimiento: fecha,
              fechaActualizacion: fecha,
            ),
          );
      expect(await repo.detectarFechasEmpatadas(idAnimal: id), hasLength(2));
      final traslado = (await repo.obtener('empate-corregir'))!;
      traslado.fechaMovimiento = fecha.add(const Duration(days: 1));
      await repo.corregir(traslado);
      expect(await repo.detectarFechasEmpatadas(idAnimal: id), isEmpty);
      traslado.fechaMovimiento = fecha;
      await expectLater(
        repo.corregirConjunto([traslado]),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(
        (await repo.obtener(traslado.idMovimiento))!.fechaMovimiento,
        fecha.add(const Duration(days: 1)),
      );
      await repo.eliminar(traslado.idMovimiento);
      expect(await repo.listar(idAnimal: id), hasLength(1));
    });

    test('valida la finca histórica en escrituras directas', () async {
      final traslado = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 2)),
      );
      final ordenos = RepositorioOrdenosDrift(bd);
      final ordeno = Ordeno(
        idOrdeno: '',
        idVaca: id,
        idFinca: fincaB,
        idUsuarioResponsable: usuario,
        fecha: fecha.add(const Duration(days: 1)),
        turno: 'mañana',
        litros: 2,
        fechaActualizacion: fecha,
      );
      await expectLater(
        ordenos.crear(ordeno),
        throwsA(isA<ErrorRepositorio>()),
      );
      ordeno.idFinca = fincaA;
      final guardado = await ordenos.crear(ordeno);
      guardado.idFinca = fincaB;
      await expectLater(
        ordenos.actualizar(guardado),
        throwsA(isA<ErrorRepositorio>()),
      );
      final eventos = RepositorioEventosReproductivosDrift(bd);
      final evento = EventoReproductivo(
        idEvento: '',
        idHembra: id,
        idFinca: fincaB,
        idUsuarioResponsable: usuario,
        tipoEvento: 'celo',
        fechaEvento: fecha.add(const Duration(days: 1)),
        precisionFecha: 'exacta',
        fechaActualizacion: fecha,
      );
      await expectLater(
        eventos.crear(evento),
        throwsA(isA<ErrorRepositorio>()),
      );
      evento.idFinca = fincaA;
      final eventoGuardado = await eventos.crear(evento);
      eventoGuardado.idFinca = fincaB;
      await expectLater(
        eventos.actualizar(eventoGuardado),
        throwsA(isA<ErrorRepositorio>()),
      );
      final jornadas = RepositorioJornadasDrift(bd);
      final jornada = await jornadas.crear(
        JornadaSanitaria(
          idJornada: '',
          idFinca: fincaA,
          idUsuarioResponsable: usuario,
          tipoAtencion: 'vacuna',
          fechaJornada: fecha.add(const Duration(days: 1)),
          fechaActualizacion: fecha,
        ),
      );
      final atenciones = RepositorioAtencionesDrift(bd);
      await expectLater(
        atenciones.crear(
          AtencionAnimal(
            idAtencion: '',
            idJornada: jornada.idJornada,
            idAnimal: id,
            estadoAtencion: 'realizada',
            fechaRealizacion: fecha.add(const Duration(days: 3)),
            fechaActualizacion: fecha,
          ),
        ),
        throwsA(isA<ErrorRepositorio>()),
      );
      final atencion = await atenciones.crear(
        AtencionAnimal(
          idAtencion: '',
          idJornada: jornada.idJornada,
          idAnimal: id,
          estadoAtencion: 'realizada',
          fechaRealizacion: fecha.add(const Duration(days: 1)),
          fechaActualizacion: fecha,
        ),
      );
      jornada.idFinca = fincaB;
      await expectLater(
        jornadas.actualizar(jornada),
        throwsA(isA<ErrorRepositorio>()),
      );
      atencion.fechaRealizacion = fecha.add(const Duration(days: 3));
      await expectLater(
        atenciones.actualizar(atencion),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(
        (await repo.obtener(traslado.idMovimiento))!.idFincaDestino,
        fincaB,
      );
    });

    test('rechaza empates de traslado y baja con el ingreso', () async {
      await expectLater(
        repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha,
        ),
        throwsA(isA<ErrorRepositorio>()),
      );
      await expectLater(
        RepositorioAnimalesDrift(bd, ahora: () => fecha).registrarBaja(
          idAnimal: id,
          idUsuarioResponsable: usuario,
          tipoMovimiento: 'venta',
          fechaMovimiento: fecha,
        ),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(await repo.listar(idAnimal: id), hasLength(1));
    });

    test(
      'impide traslados y bajas que contradicen actividades existentes',
      () async {
        final ordenos = RepositorioOrdenosDrift(bd);
        await ordenos.crear(
          Ordeno(
            idOrdeno: '',
            idVaca: id,
            idFinca: fincaA,
            idUsuarioResponsable: usuario,
            fecha: fecha.add(const Duration(days: 3)),
            turno: 'mañana',
            litros: 3,
            fechaActualizacion: fecha,
          ),
        );
        await expectLater(
          repo.trasladar(
            idAnimal: id,
            idFincaDestino: fincaB,
            idUsuarioResponsable: usuario,
            fechaMovimiento: fecha.add(const Duration(days: 2)),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        final animales = RepositorioAnimalesDrift(
          bd,
          ahora: () => fecha.add(const Duration(days: 4)),
        );
        await expectLater(
          animales.registrarBaja(
            idAnimal: id,
            idUsuarioResponsable: usuario,
            tipoMovimiento: 'venta',
            fechaMovimiento: fecha.add(const Duration(days: 2)),
          ),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(await repo.listar(idAnimal: id), hasLength(1));
        expect((await animales.obtener(id))!.idFincaActual, fincaA);
      },
    );

    test('detecta empates heredados sin elegir un orden arbitrario', () async {
      await bd
          .into(bd.movimientosInventario)
          .insert(
            MovimientosInventarioCompanion.insert(
              idMovimiento: 'empate',
              idAnimal: id,
              idFincaOrigen: const Value(fincaA),
              idFincaDestino: const Value(fincaB),
              idUsuarioResponsable: usuario,
              tipoMovimiento: 'traslado',
              fechaMovimiento: fecha,
              fechaActualizacion: fecha,
            ),
          );
      expect(await repo.detectarFechasEmpatadas(idAnimal: id), hasLength(2));
      final ordeno = Ordeno(
        idOrdeno: '',
        idVaca: id,
        idFinca: fincaA,
        idUsuarioResponsable: usuario,
        fecha: fecha,
        turno: 'mañana',
        litros: 1,
        fechaActualizacion: fecha,
      );
      await expectLater(
        RepositorioOrdenosDrift(bd).crear(ordeno),
        throwsA(isA<ErrorRepositorio>()),
      );
    });

    test(
      'corrige una jornada compartida y valida a todos los animales',
      () async {
        final otro = await RepositorioAnimalesDrift(bd, ahora: () => fecha)
            .registrarExistente(
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              codigoInterno: 'T-002',
              sexo: 'hembra',
              categoria: 'vaca',
              precisionFechaNacimiento: 'exacta',
              fechaNacimiento: DateTime.utc(2020),
            );
        final movimiento = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 3)),
        );
        final dia = fecha.add(const Duration(days: 2));
        final jornada = await RepositorioJornadasDrift(bd).crear(
          JornadaSanitaria(
            idJornada: '',
            idFinca: fincaA,
            idUsuarioResponsable: usuario,
            tipoAtencion: 'vacuna',
            fechaJornada: dia,
            fechaActualizacion: fecha,
          ),
        );
        final atenciones = RepositorioAtencionesDrift(bd);
        await atenciones.crear(
          AtencionAnimal(
            idAtencion: '',
            idJornada: jornada.idJornada,
            idAnimal: id,
            estadoAtencion: 'realizada',
            fechaRealizacion: dia,
            fechaActualizacion: fecha,
          ),
        );
        final atencionOtro = await atenciones.crear(
          AtencionAnimal(
            idAtencion: '',
            idJornada: jornada.idJornada,
            idAnimal: otro.idAnimal,
            estadoAtencion: 'realizada',
            fechaRealizacion: dia,
            fechaActualizacion: fecha,
          ),
        );
        final jornadaAnterior = await RepositorioJornadasDrift(bd).crear(
          JornadaSanitaria(
            idJornada: '',
            idFinca: fincaA,
            idUsuarioResponsable: usuario,
            tipoAtencion: 'vacuna',
            fechaJornada: dia,
            fechaActualizacion: fecha,
          ),
        );
        movimiento.fechaMovimiento = fecha.add(const Duration(days: 1));
        jornada.idFinca = fincaB;
        await expectLater(
          repo.corregirConjunto([movimiento], jornadas: [jornada]),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(
          (await RepositorioJornadasDrift(bd).obtener(jornada.idJornada))!
              .idFinca,
          fincaA,
        );
        atencionOtro.idJornada = jornadaAnterior.idJornada;
        await repo.corregirConjunto(
          [movimiento],
          jornadas: [jornada],
          atenciones: [atencionOtro],
        );
        expect(
          (await atenciones.obtener(atencionOtro.idAtencion))!.idJornada,
          jornadaAnterior.idJornada,
        );
        expect(
          (await RepositorioJornadasDrift(bd).obtener(jornada.idJornada))!
              .idFinca,
          fincaB,
        );
      },
    );

    test('anula traslado y corrige actividad en una transacción', () async {
      final traslado = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 1)),
      );
      final ordenos = RepositorioOrdenosDrift(bd);
      final ordeno = await ordenos.crear(
        Ordeno(
          idOrdeno: '',
          idVaca: id,
          idFinca: fincaB,
          idUsuarioResponsable: usuario,
          fecha: fecha.add(const Duration(days: 2)),
          turno: 'mañana',
          litros: 4,
          fechaActualizacion: fecha,
        ),
      );
      await expectLater(
        repo.eliminar(traslado.idMovimiento),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(await repo.obtener(traslado.idMovimiento), isNotNull);
      ordeno.idFinca = fincaA;
      await repo.eliminar(traslado.idMovimiento, ordenos: [ordeno]);
      expect(await repo.obtener(traslado.idMovimiento), isNull);
      expect((await ordenos.obtener(ordeno.idOrdeno))!.idFinca, fincaA);
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaA,
      );
    });

    test(
      'anula traslado y corrige el origen de un movimiento posterior',
      () async {
        final primero = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 1)),
        );
        final segundo = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaC,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 2)),
        );
        await expectLater(
          repo.eliminar(primero.idMovimiento),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(await repo.obtener(primero.idMovimiento), isNotNull);
        segundo.idFincaOrigen = fincaA;
        await repo.eliminar(primero.idMovimiento, movimientos: [segundo]);
        expect(await repo.obtener(primero.idMovimiento), isNull);
        expect(
          (await repo.obtener(segundo.idMovimiento))!.idFincaOrigen,
          fincaA,
        );
        expect(
          (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
          fincaC,
        );
      },
    );

    test('corrige movimientos y actividades en una transacción', () async {
      final primero = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 2)),
      );
      final segundo = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaC,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 4)),
      );
      final dia = fecha.add(const Duration(days: 3));
      final jornada = await RepositorioJornadasDrift(bd).crear(
        JornadaSanitaria(
          idJornada: '',
          idFinca: fincaB,
          idUsuarioResponsable: usuario,
          tipoAtencion: 'vacuna',
          fechaJornada: dia,
          fechaActualizacion: fecha,
        ),
      );
      await RepositorioAtencionesDrift(bd).crear(
        AtencionAnimal(
          idAtencion: '',
          idJornada: jornada.idJornada,
          idAnimal: id,
          estadoAtencion: 'realizada',
          fechaRealizacion: dia,
          fechaActualizacion: fecha,
        ),
      );
      final ordeno = await RepositorioOrdenosDrift(bd).crear(
        Ordeno(
          idOrdeno: '',
          idVaca: id,
          idFinca: fincaB,
          idUsuarioResponsable: usuario,
          fecha: dia,
          turno: 'mañana',
          litros: 4,
          fechaActualizacion: fecha,
        ),
      );
      final evento = await RepositorioEventosReproductivosDrift(bd).crear(
        EventoReproductivo(
          idEvento: '',
          idHembra: id,
          idFinca: fincaB,
          idUsuarioResponsable: usuario,
          tipoEvento: 'celo',
          fechaEvento: dia,
          precisionFecha: 'exacta',
          fechaActualizacion: fecha,
        ),
      );
      primero.idFincaDestino = fincaC;
      segundo.idFincaOrigen = fincaC;
      segundo.idFincaDestino = fincaB;
      jornada.idFinca = fincaC;
      ordeno.idFinca = fincaC;
      evento.idFinca = fincaC;
      await expectLater(
        repo.corregirConjunto(
          [primero, segundo],
          jornadas: [jornada],
          eventos: [evento],
        ),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(
        (await RepositorioJornadasDrift(bd).obtener(jornada.idJornada))!
            .idFinca,
        fincaB,
      );
      expect(
        (await repo.obtener(primero.idMovimiento))!.idFincaDestino,
        fincaB,
      );
      await repo.corregirConjunto(
        [primero, segundo],
        jornadas: [jornada],
        eventos: [evento],
        ordenos: [ordeno],
      );
      expect(
        (await RepositorioJornadasDrift(bd).obtener(jornada.idJornada))!
            .idFinca,
        fincaC,
      );
      expect(
        (await RepositorioOrdenosDrift(bd).obtener(ordeno.idOrdeno))!.idFinca,
        fincaC,
      );
      expect(
        (await RepositorioEventosReproductivosDrift(bd)
                .obtener(evento.idEvento))!
            .idFinca,
        fincaC,
      );
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaB,
      );
    });

    test(
      'corrige una cadena completa de traslados en una transacción',
      () async {
        final primero = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 2)),
        );
        final segundo = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaC,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 4)),
        );
        primero.idFincaDestino = fincaC;
        segundo.idFincaOrigen = fincaC;
        segundo.idFincaDestino = fincaB;
        await repo.corregirConjunto([primero, segundo]);
        expect(
          (await repo.obtener(primero.idMovimiento))!.idFincaDestino,
          fincaC,
        );
        expect(
          (await repo.obtener(segundo.idMovimiento))!.idFincaOrigen,
          fincaC,
        );
        expect(
          (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
          fincaB,
        );
        primero.idFincaDestino = fincaB;
        await expectLater(
          repo.corregirConjunto([primero]),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(
          (await repo.obtener(primero.idMovimiento))!.idFincaDestino,
          fincaC,
        );
      },
    );

    test(
      'baja anterior o simultánea al traslado se rechaza sin cambios',
      () async {
        final traslado = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 2)),
        );
        final animales = RepositorioAnimalesDrift(
          bd,
          ahora: () => fecha.add(const Duration(days: 5)),
        );
        for (final fechaBaja in [
          fecha.add(const Duration(days: 1)),
          traslado.fechaMovimiento,
        ]) {
          await expectLater(
            animales.registrarBaja(
              idAnimal: id,
              idUsuarioResponsable: usuario,
              tipoMovimiento: 'venta',
              fechaMovimiento: fechaBaja,
            ),
            throwsA(
              isA<ErrorRepositorio>().having(
                (e) => e.codigo,
                'código',
                CodigoErrorRepositorio.datosInvalidos,
              ),
            ),
          );
        }
        expect(await repo.listar(idAnimal: id), hasLength(2));
        expect((await animales.obtener(id))!.idFincaActual, fincaB);
        await animales.registrarBaja(
          idAnimal: id,
          idUsuarioResponsable: usuario,
          tipoMovimiento: 'muerte',
          fechaMovimiento: fecha.add(const Duration(days: 3)),
        );
        final baja = (await repo.listar(idAnimal: id)).first;
        expect(baja.tipoMovimiento, 'muerte');
        expect(baja.idFincaOrigen, fincaB);
      },
    );

    test(
      'actualizar registros inexistentes informa error de dominio',
      () async {
        const ausente = '30000000-0000-4000-8000-000000000099';
        final actualizaciones = <Future<dynamic> Function()>[
          () => RepositorioAnimalesDrift(bd).actualizar(
            Animal(
              idAnimal: ausente,
              idFincaActual: fincaA,
              codigoInterno: 'X',
              sexo: 'hembra',
              categoria: 'vaca',
              precisionFechaNacimiento: 'desconocida',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioFincasDrift(bd).actualizar(
            Finca(
              idFinca: ausente,
              nombre: 'Finca',
              municipio: 'Tarija',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioUsuariosDrift(bd).actualizar(
            Usuario(
              idUsuario: ausente,
              nombre: 'Ana',
              apellido: 'Pérez',
              estado: 'activo',
              rolGeneral: 'usuario',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioAsignacionesDrift(bd).actualizar(
            AsignacionFinca(
              idAsignacion: ausente,
              idFinca: fincaA,
              idUsuario: usuario,
              rolEnFinca: 'encargado',
              fechaAsignacion: fecha,
              estado: 'activo',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioJornadasDrift(bd).actualizar(
            JornadaSanitaria(
              idJornada: ausente,
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              tipoAtencion: 'vacuna',
              fechaJornada: fecha,
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioAtencionesDrift(bd).actualizar(
            AtencionAnimal(
              idAtencion: ausente,
              idJornada: ausente,
              idAnimal: id,
              estadoAtencion: 'pendiente',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioOrdenosDrift(bd).actualizar(
            Ordeno(
              idOrdeno: ausente,
              idVaca: id,
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              fecha: fecha,
              turno: 'mañana',
              litros: 2,
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioEventosReproductivosDrift(bd).actualizar(
            EventoReproductivo(
              idEvento: ausente,
              idHembra: id,
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              tipoEvento: 'parto',
              fechaEvento: fecha,
              precisionFecha: 'exacta',
              fechaActualizacion: fecha,
            ),
          ),
          () => RepositorioEvidenciasDrift(bd).actualizar(
            EvidenciaFotografica(
              idEvidencia: ausente,
              idAnimal: id,
              fechaCaptura: fecha,
              rutaLocal: 'foto.jpg',
              fechaActualizacion: fecha,
            ),
          ),
          () => repo.actualizarObservaciones(ausente, 'sin datos'),
        ];
        for (final actualizar in actualizaciones) {
          await expectLater(
            actualizar(),
            throwsA(
              isA<ErrorRepositorio>().having(
                (e) => e.codigo,
                'código',
                CodigoErrorRepositorio.referenciaInexistente,
              ),
            ),
          );
        }
      },
    );

    test('corrige destino, fecha y tipo del último traslado', () async {
      final traslado = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 1)),
      );
      traslado.idFincaDestino = fincaC;
      traslado.fechaMovimiento = fecha.add(const Duration(days: 2));
      var corregido = await repo.corregir(traslado);
      expect(corregido.idFincaDestino, fincaC);
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaC,
      );
      corregido.tipoMovimiento = 'venta';
      corregido.idFincaDestino = null;
      corregido = await repo.corregir(corregido);
      expect(corregido.tipoMovimiento, 'venta');
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaA,
      );
      expect(
        (await RepositorioAnimalesDrift(bd).listar(soloActivos: true)),
        isEmpty,
      );
    });

    test(
      'rechaza fechas anteriores, destino inexistente y cambios no recientes',
      () async {
        final primero = (await repo.listar(idAnimal: id)).single;
        final traslado = await repo.trasladar(
          idAnimal: id,
          idFincaDestino: fincaB,
          idUsuarioResponsable: usuario,
          fechaMovimiento: fecha.add(const Duration(days: 2)),
        );
        primero.observaciones = 'Cambio';
        expect((await repo.corregir(primero)).observaciones, 'Cambio');
        traslado.fechaMovimiento = fecha.subtract(const Duration(days: 1));
        await expectLater(
          repo.corregir(traslado),
          throwsA(isA<ErrorRepositorio>()),
        );
        traslado.fechaMovimiento = fecha.add(const Duration(days: 3));
        traslado.idFincaDestino = 'inexistente';
        await expectLater(
          repo.corregir(traslado),
          throwsA(isA<ErrorRepositorio>()),
        );
        expect(
          (await repo.obtener(traslado.idMovimiento))!.idFincaDestino,
          fincaB,
        );
        expect(
          (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
          fincaB,
        );
      },
    );

    test('corrige movimiento anterior si respeta toda la secuencia', () async {
      final primero = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaB,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 2)),
      );
      final segundo = await repo.trasladar(
        idAnimal: id,
        idFincaDestino: fincaC,
        idUsuarioResponsable: usuario,
        fechaMovimiento: fecha.add(const Duration(days: 4)),
      );
      primero.fechaMovimiento = fecha.add(const Duration(days: 3));
      await repo.corregir(primero);
      expect(
        (await repo.obtener(primero.idMovimiento))!.fechaMovimiento,
        fecha.add(const Duration(days: 3)),
      );
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaC,
      );
      primero.idFincaDestino = fincaA;
      await expectLater(
        repo.corregir(primero),
        throwsA(isA<ErrorRepositorio>()),
      );
      primero.idFincaDestino = fincaC;
      await expectLater(
        repo.corregir(primero),
        throwsA(isA<ErrorRepositorio>()),
      );
      await expectLater(
        repo.eliminar(primero.idMovimiento),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect((await repo.obtener(segundo.idMovimiento))!.idFincaOrigen, fincaB);
      expect(
        (await RepositorioAnimalesDrift(bd).obtener(id))!.idFincaActual,
        fincaC,
      );
    });

    test('no anula ingreso si el animal tiene ordeños', () async {
      await bd
          .into(bd.ordenos)
          .insert(
            OrdenosCompanion.insert(
              idOrdeno: '30000000-0000-4000-8000-000000000005',
              idVaca: id,
              idFinca: fincaA,
              idUsuarioResponsable: usuario,
              fecha: fecha,
              turno: 'mañana',
              litros: 5,
              fechaActualizacion: fecha,
            ),
          );
      final ingreso = (await repo.listar(idAnimal: id)).single;
      await expectLater(
        repo.eliminar(ingreso.idMovimiento),
        throwsA(isA<ErrorRepositorio>()),
      );
      expect(await repo.obtener(ingreso.idMovimiento), isNotNull);
      expect(await RepositorioAnimalesDrift(bd).obtener(id), isNotNull);
    });
  });
}
