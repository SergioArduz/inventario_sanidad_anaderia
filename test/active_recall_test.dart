import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/active_recall_providers.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/active_recall_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

final ahora = DateTime(2026, 12, 10, 12);
Future<(BaseDeDatos, ProviderContainer)> preparar() async {
  final bd = BaseDeDatos(NativeDatabase.memory());
  await bd
      .into(bd.fincas)
      .insert(
        FincasCompanion.insert(
          idFinca: 'f',
          nombre: 'Finca',
          municipio: 'Tarija',
          fechaActualizacion: ahora,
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
          fechaActualizacion: ahora,
        ),
      );
  for (final e in [('a', 'Luna'), ('b', 'Sol')]) {
    await bd
        .into(bd.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: e.$1,
            idFincaActual: 'f',
            codigoInterno: e.$1,
            nombre: Value(e.$2),
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            fechaActualizacion: ahora,
          ),
        );
  }
  final container = ProviderContainer(
    overrides: [
      baseDeDatosProvider.overrideWithValue(bd),
      relojRecallProvider.overrideWithValue(() => ahora),
    ],
  );
  return (bd, container);
}

Future<void> cerrar(BaseDeDatos bd, ProviderContainer container) async {
  container.dispose();
  await bd.close();
}

Future<void> elegirYRevelar(
  ActiveRecallViewModel vm,
  ProviderContainer c,
) async {
  final opciones = c.read(activeRecallProvider).opciones;
  await vm.onEvent(SeleccionarRespuesta(opciones.first));
  await vm.onEvent(const RevelarRespuesta());
}

void main() {
  test('sanidad: registros reales y datos insuficientes', () async {
    final (bd, c) = await preparar();
    addTearDown(() => cerrar(bd, c));
    final vm = c.read(activeRecallProvider.notifier);
    await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
    expect(
      c.read(activeRecallProvider).avisos,
      contains(contains('atenciones pendientes')),
    );
    for (final j in [('j1', 'vacunación'), ('j2', 'desparasitación')]) {
      await bd
          .into(bd.jornadasSanitarias)
          .insert(
            JornadasSanitariasCompanion.insert(
              idJornada: j.$1,
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              tipoAtencion: j.$2,
              fechaJornada: ahora,
              fechaActualizacion: ahora,
            ),
          );
    }
    await bd
        .into(bd.atencionesAnimal)
        .insert(
          AtencionesAnimalCompanion.insert(
            idAtencion: 'at',
            idJornada: 'j1',
            idAnimal: 'a',
            estadoAtencion: 'pendiente',
            fechaActualizacion: ahora,
          ),
        );
    await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
    expect(c.read(activeRecallProvider).categoria, 'Sanidad');
    expect(c.read(activeRecallProvider).respuestaCorrecta, isNull);
    await elegirYRevelar(vm, c);
    expect(c.read(activeRecallProvider).respuestaCorrecta, 'vacunación');
    expect(c.read(activeRecallProvider).opciones, contains('desparasitación'));
  });
  test('parto: fecha estimada y datos insuficientes', () async {
    final (bd, c) = await preparar();
    addTearDown(() => cerrar(bd, c));
    final vm = c.read(activeRecallProvider.notifier);
    await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
    expect(
      c.read(activeRecallProvider).avisos,
      contains(contains('fecha probable')),
    );
    await bd
        .into(bd.eventosReproductivos)
        .insert(
          EventosReproductivosCompanion.insert(
            idEvento: 'e',
            idHembra: 'a',
            idFinca: 'f',
            idUsuarioResponsable: 'u',
            tipoEvento: 'preñez',
            fechaEvento: DateTime(2026, 11, 1),
            precisionFecha: 'exacta',
            fechaProbableParto: Value(DateTime(2027, 3, 15)),
            fechaActualizacion: ahora,
          ),
        );
    await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
    expect(c.read(activeRecallProvider).pregunta, contains('estimada'));
    await elegirYRevelar(vm, c);
    expect(
      c.read(activeRecallProvider).respuestaCorrecta,
      '15/03/2027 (estimada)',
    );
    await bd
        .into(bd.eventosReproductivos)
        .insert(
          EventosReproductivosCompanion.insert(
            idEvento: 'p',
            idHembra: 'a',
            idFinca: 'f',
            idUsuarioResponsable: 'u',
            tipoEvento: 'parto',
            fechaEvento: DateTime(2026, 12, 1),
            precisionFecha: 'exacta',
            fechaActualizacion: ahora,
          ),
        );
    await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
    expect(
      c.read(activeRecallProvider).avisos,
      contains(contains('fecha probable')),
    );
  });
  test(
    'producción: suma siete días, omite un solo registro y empate',
    () async {
      final (bd, c) = await preparar();
      addTearDown(() => cerrar(bd, c));
      final vm = c.read(activeRecallProvider.notifier);
      Future<void> ordeno(
        String id,
        String vaca,
        DateTime fecha,
        double litros,
      ) async => bd
          .into(bd.ordenos)
          .insert(
            OrdenosCompanion.insert(
              idOrdeno: id,
              idVaca: vaca,
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              fecha: fecha,
              turno: 'mañana',
              litros: litros,
              fechaActualizacion: ahora,
            ),
          );
      await ordeno('1', 'a', DateTime(2026, 12, 4), 3);
      await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
      expect(
        c.read(activeRecallProvider).avisos,
        contains(contains('dos vacas')),
      );
      await ordeno('2', 'a', DateTime(2026, 12, 10), 2);
      await ordeno('3', 'b', DateTime(2026, 12, 9), 4);
      await ordeno('4', 'b', DateTime(2026, 12, 3), 99);
      await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
      expect(c.read(activeRecallProvider).categoria, 'Producción');
      await elegirYRevelar(vm, c);
      expect(c.read(activeRecallProvider).respuestaCorrecta, 'Luna (a)');
      await ordeno('5', 'b', DateTime(2026, 12, 9), 1);
      await vm.onEvent(const IniciarSesion(ModoRecall.miHato));
      expect(
        c.read(activeRecallProvider).avisos,
        contains(contains('sin empate')),
      );
    },
  );
  test('respuesta oculta, etapas, repetición y resumen', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final vm = c.read(activeRecallProvider.notifier);
    await vm.onEvent(const IniciarSesion(ModoRecall.protocolos));
    final primero = c.read(activeRecallProvider);
    expect(primero.respuestaCorrecta, isNull);
    expect(primero.fuente, isNull);
    await vm.onEvent(const RevelarRespuesta());
    expect(c.read(activeRecallProvider).fase, FaseRecall.pregunta);
    await vm.onEvent(const EscribirRespuesta('mi recuerdo'));
    await vm.onEvent(const RevelarRespuesta());
    expect(c.read(activeRecallProvider).respuestaCorrecta, 'A un veterinario');
    await vm.onEvent(const Autoevaluar(ResultadoRecall.olvidado));
    await vm.onEvent(const SiguienteTarjeta());
    for (var i = 0; i < 11; i++) {
      await elegirYRevelar(vm, c);
      await vm.onEvent(const Autoevaluar(ResultadoRecall.bien));
      await vm.onEvent(const SiguienteTarjeta());
    }
    expect(c.read(activeRecallProvider).pregunta, primero.pregunta);
    expect(c.read(activeRecallProvider).respuestaCorrecta, isNull);
    await elegirYRevelar(vm, c);
    await vm.onEvent(const Autoevaluar(ResultadoRecall.facil));
    await vm.onEvent(const SiguienteTarjeta());
    expect(c.read(activeRecallProvider).fase, FaseRecall.resumen);
    expect(
      c
          .read(activeRecallProvider)
          .resumen['Sanidad']![ResultadoRecall.olvidado],
      1,
    );
    expect(c.read(activeRecallProvider).respondidas, 13);
  });
}
