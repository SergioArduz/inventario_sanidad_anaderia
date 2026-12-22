import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/active_recall_providers.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/active_recall_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

class AnimalesConFallo extends Fake implements RepositorioAnimales {
  int consultas = 0;
  @override
  Future<List<Animal>> listar({
    String? busqueda,
    bool soloActivos = false,
  }) async {
    consultas++;
    if (consultas == 1) throw StateError('error técnico');
    return [];
  }
}

final hoy = DateTime(2026, 12, 10, 12);
Future<(BaseDeDatos, ProviderContainer)> preparar() async {
  final bd = BaseDeDatos(NativeDatabase.memory());
  await bd
      .into(bd.fincas)
      .insert(
        FincasCompanion.insert(
          idFinca: 'f',
          nombre: 'Finca',
          municipio: 'Tarija',
          fechaActualizacion: hoy,
        ),
      );
  await bd
      .into(bd.usuarios)
      .insert(
        UsuariosCompanion.insert(
          idUsuario: 'u',
          nombre: 'Ana',
          apellido: 'Pérez',
          estado: 'activo',
          rolGeneral: 'productor',
          fechaActualizacion: hoy,
        ),
      );
  for (final a in [('a', 'Luna'), ('b', 'Sol')]) {
    await bd
        .into(bd.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: a.$1,
            idFincaActual: 'f',
            codigoInterno: a.$1,
            nombre: Value(a.$2),
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            fechaActualizacion: hoy,
          ),
        );
  }
  final c = ProviderContainer(
    overrides: [
      baseDeDatosProvider.overrideWithValue(bd),
      relojRecallProvider.overrideWithValue(() => hoy),
    ],
  );
  return (bd, c);
}

void main() {
  test(
    'compara solo los movimientos, atenciones realizadas y ordeños del día',
    () async {
      final (bd, c) = await preparar();
      addTearDown(() async {
        c.dispose();
        await bd.close();
      });
      Future<void> movimiento(
        String id,
        String animal,
        DateTime fecha,
        String tipo,
      ) async => bd
          .into(bd.movimientosInventario)
          .insert(
            MovimientosInventarioCompanion.insert(
              idMovimiento: id,
              idAnimal: animal,
              idUsuarioResponsable: 'u',
              tipoMovimiento: tipo,
              fechaMovimiento: fecha,
              fechaActualizacion: hoy,
            ),
          );
      await movimiento('m1', 'a', DateTime(2026, 12, 10, 0), 'compra');
      await movimiento('m2', 'b', DateTime(2026, 12, 10, 10), 'venta');
      await movimiento('m3', 'a', DateTime(2026, 12, 9, 23, 59), 'compra');
      await movimiento('m4', 'a', DateTime(2026, 12, 11, 0), 'compra');
      await bd
          .into(bd.jornadasSanitarias)
          .insert(
            JornadasSanitariasCompanion.insert(
              idJornada: 'j',
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              tipoAtencion: 'vacunación',
              fechaJornada: hoy,
              fechaActualizacion: hoy,
            ),
          );
      Future<void> atencion(
        String id,
        String animal,
        DateTime? realizada,
        DateTime? proxima,
      ) async => bd
          .into(bd.atencionesAnimal)
          .insert(
            AtencionesAnimalCompanion.insert(
              idAtencion: id,
              idJornada: 'j',
              idAnimal: animal,
              estadoAtencion: realizada == null ? 'pendiente' : 'realizada',
              fechaRealizacion: Value(realizada),
              fechaProximaIndicada: Value(proxima),
              fechaActualizacion: hoy,
            ),
          );
      await atencion('at1', 'b', DateTime(2026, 12, 10, 9), null);
      await atencion('at2', 'a', null, DateTime(2026, 12, 10, 11));
      await atencion('at3', 'a', DateTime(2026, 12, 9, 9), null);
      Future<void> ordeno(String id, DateTime fecha, double litros) async => bd
          .into(bd.ordenos)
          .insert(
            OrdenosCompanion.insert(
              idOrdeno: id,
              idVaca: 'a',
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              fecha: fecha,
              turno: 'mañana',
              litros: litros,
              fechaActualizacion: hoy,
            ),
          );
      await ordeno('o1', DateTime(2026, 12, 10, 23, 59, 59), 5);
      await ordeno('o2', DateTime(2026, 12, 11), 8);
      final vm = c.read(activeRecallProvider.notifier);
      expect(c.read(activeRecallProvider).movimientos, isEmpty);
      await vm.onEvent(const CompararJornada());
      expect(c.read(activeRecallProvider).fase, FaseRecall.recordando);
      await vm.onEvent(const ActualizarRecuerdo('Hoy atendí a Sol.'));
      expect(c.read(activeRecallProvider).atenciones, isEmpty);
      await vm.onEvent(const CompararJornada());
      final resultado = c.read(activeRecallProvider);
      expect(resultado.fase, FaseRecall.comparacion);
      expect(resultado.recuerdo, 'Hoy atendí a Sol.');
      expect(resultado.movimientos.map((e) => e.descripcion), [
        'Luna (a) · compra',
        'Sol (b) · venta',
      ]);
      expect(
        resultado.atenciones.single.descripcion,
        'Sol (b) · vacunación · realizada',
      );
      expect(
        resultado.ordenos.single.descripcion,
        'Luna (a) · mañana · 5.0 litros',
      );
      expect(() => resultado.movimientos.clear(), throwsUnsupportedError);
      await vm.onEvent(const EvaluarRecuerdo(ResultadoRecall.bien));
      expect(c.read(activeRecallProvider).resultado, ResultadoRecall.bien);
      await vm.onEvent(const ReiniciarRepaso());
      expect(c.read(activeRecallProvider).recuerdo, isEmpty);
      expect(c.read(activeRecallProvider).movimientos, isEmpty);
    },
  );
  test('jornada sin registros mantiene categorías vacías', () async {
    final (bd, c) = await preparar();
    addTearDown(() async {
      c.dispose();
      await bd.close();
    });
    final vm = c.read(activeRecallProvider.notifier);
    await vm.onEvent(const ActualizarRecuerdo('No recuerdo actividades.'));
    await vm.onEvent(const CompararJornada());
    final estado = c.read(activeRecallProvider);
    expect(estado.fase, FaseRecall.comparacion);
    expect(estado.movimientos, isEmpty);
    expect(estado.atenciones, isEmpty);
    expect(estado.ordenos, isEmpty);
  });
  test('un fallo no borra el recuerdo y permite reintentar', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final repositorio = AnimalesConFallo();
    final c = ProviderContainer(
      overrides: [
        relojRecallProvider.overrideWithValue(() => hoy),
        baseDeDatosProvider.overrideWithValue(bd),
        repositorioAnimalesProvider.overrideWithValue(repositorio),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await bd.close();
    });
    final vm = c.read(activeRecallProvider.notifier);
    await vm.onEvent(const ActualizarRecuerdo('Recuerdo un ordeño.'));
    expect(repositorio.consultas, 0);
    await vm.onEvent(const CompararJornada());
    expect(repositorio.consultas, 1);
    expect(c.read(activeRecallProvider).fase, FaseRecall.error);
    expect(c.read(activeRecallProvider).recuerdo, 'Recuerdo un ordeño.');
    expect(c.read(activeRecallProvider).error, isNot(contains('técnico')));
    await vm.onEvent(const CompararJornada());
    expect(repositorio.consultas, 2);
    expect(c.read(activeRecallProvider).fase, FaseRecall.comparacion);
  });
}
