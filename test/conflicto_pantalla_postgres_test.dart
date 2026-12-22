import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_movimientos_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/pantalla_animales.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

class _BindingPostgres extends LiveTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

Future<void> esperar(
  WidgetTester tester,
  Finder finder, {
  bool desaparece = false,
}) async {
  final limite = DateTime.now().add(const Duration(seconds: 8));
  while (finder.evaluate().isEmpty != desaparece &&
      DateTime.now().isBefore(limite)) {
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(finder, desaparece ? findsNothing : findsOneWidget);
  await tester.pumpAndSettle();
}

void main() {
  final url = Platform.environment['SYNC_TEST_URL'];
  final token = Platform.environment['SYNC_TEST_TOKEN'] ?? '';
  if (url != null) {
    _BindingPostgres().framePolicy =
        LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  }
  for (final servidor in [true, false]) {
    testWidgets(
      'guarda y sincroniza ficha combinada con historial ${servidor ? 'remoto' : 'local'}',
      (tester) async {
        final a = BaseDeDatos(NativeDatabase.memory());
        final b = BaseDeDatos(NativeDatabase.memory());
        addTearDown(a.close);
        addTearDown(b.close);
        final repoA = RepositorioAnimalesDrift(a);
        final repoB = RepositorioAnimalesDrift(b);
        final syncA = SincronizadorRelacional(a, url!, token: token);
        final syncB = SincronizadorRelacional(b, url, token: token);
        const uuid = Uuid();
        final origen = uuid.v4(), destino = uuid.v4(), usuario = uuid.v4();
        final fecha = DateTime.now().toUtc().subtract(const Duration(days: 2));
        for (final (id, nombre) in [(origen, 'Origen'), (destino, 'Destino')]) {
          await a
              .into(a.fincas)
              .insert(
                FincasCompanion.insert(
                  idFinca: id,
                  nombre: nombre,
                  municipio: 'Tarija',
                  fechaActualizacion: fecha,
                ),
              );
        }
        await a
            .into(a.usuarios)
            .insert(
              UsuariosCompanion.insert(
                idUsuario: usuario,
                nombre: 'Ana',
                apellido: 'Prueba',
                estado: 'activo',
                rolGeneral: 'productor',
                fechaActualizacion: fecha,
              ),
            );
        final creado = await RepositorioAnimalesDrift(a, ahora: () => fecha)
            .registrarExistente(
              idFinca: origen,
              idUsuarioResponsable: usuario,
              codigoInterno: 'UI-${uuid.v4()}',
              sexo: 'hembra',
              categoria: 'vaca',
              precisionFechaNacimiento: 'desconocida',
            );
        final id = creado.idAnimal;
        await syncA.sincronizar();
        await syncB.sincronizar();
        final local = (await repoA.obtener(id))!..nombre = 'Nombre local';
        final remoto = (await repoB.obtener(id))!..arete = 'Arete remoto';
        await repoA.actualizar(local);
        await repoB.actualizar(remoto);
        final fechaMovimiento = fecha.add(const Duration(days: 1));
        if (!servidor) {
          await a
              .into(a.ordenos)
              .insert(
                OrdenosCompanion.insert(
                  idOrdeno: uuid.v4(),
                  idVaca: id,
                  idFinca: origen,
                  idUsuarioResponsable: usuario,
                  fecha: fechaMovimiento.subtract(const Duration(hours: 1)),
                  turno: 'mañana',
                  litros: 5,
                  fechaActualizacion: fechaMovimiento,
                ),
              );
        }
        await repoA.registrarBaja(
          idAnimal: id,
          idUsuarioResponsable: usuario,
          tipoMovimiento: 'venta',
          fechaMovimiento: fechaMovimiento,
        );
        final traslado = await RepositorioMovimientosDrift(b).trasladar(
          idAnimal: id,
          idFincaDestino: destino,
          idUsuarioResponsable: usuario,
          fechaMovimiento: servidor
              ? fechaMovimiento
              : fechaMovimiento.subtract(const Duration(hours: 2)),
        );
        await syncB.sincronizar();
        await expectLater(syncA.sincronizar(), throwsFormatException);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [baseDeDatosProvider.overrideWithValue(a)],
            child: const MaterialApp(home: PantallaAnimales()),
          ),
        );
        final revisar = find.text('Revisar');
        await esperar(tester, revisar);
        await tester.tap(revisar);
        await esperar(tester, find.text('Revisar cambios'));
        final guardar = find.widgetWithText(FilledButton, 'Guardar selección');
        expect(tester.widget<FilledButton>(guardar).onPressed, isNull);
        if (!servidor) {
          await tester.tap(find.text('Conservar historial del servidor'));
          await tester.pump();
          await tester.tap(guardar);
          await esperar(
            tester,
            find.text('Un ordeño contradice el historial.'),
          );
          expect((await repoA.obtener(id))!.estadoSync, 'enConflicto');
          expect(
            await a
                .customSelect('SELECT * FROM archivo_movimientos_conflicto')
                .get(),
            isEmpty,
          );
          await tester.tap(revisar);
          await esperar(tester, find.text('Revisar cambios'));
        }
        final historial = find.text(
          'Conservar historial del ${servidor ? 'servidor' : 'dispositivo'}',
        );
        await tester.ensureVisible(historial);
        await tester.tap(historial);
        final arete = find.text('Servidor: Arete remoto');
        await tester.ensureVisible(arete);
        await tester.tap(arete);
        await tester.pump();
        await tester.tap(guardar);
        await esperar(tester, find.text('Revisar cambios'), desaparece: true);
        final combinado = (await repoA.obtener(id))!;
        expect(combinado.nombre, 'Nombre local');
        expect(combinado.arete, 'Arete remoto');
        expect(combinado.idFincaActual, servidor ? destino : origen);
        expect(combinado.estadoSync, 'pendiente');
        expect(
          await a
              .customSelect('SELECT * FROM archivo_movimientos_conflicto')
              .get(),
          hasLength(1),
        );

        await tester.tap(find.text('Sincronizar animales'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'URL de la API'),
          url,
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Clave de acceso'),
          token,
        );
        await tester.tap(find.text('Sincronizar'));
        await esperar(tester, find.textContaining('Sincronización terminada.'));
        expect((await repoA.obtener(id))!.estadoSync, 'sincronizado');

        await syncB.sincronizar();
        final recibido = (await repoB.obtener(id))!;
        expect(recibido.nombre, 'Nombre local');
        expect(recibido.arete, 'Arete remoto');
        expect(recibido.idFincaActual, servidor ? destino : origen);
        final movimientos = await RepositorioMovimientosDrift(b)
            .listar(idAnimal: id);
        expect(movimientos.reversed.map((m) => m.tipoMovimiento), [
          'altaInicial',
          servidor ? 'traslado' : 'venta',
        ]);
        final filaTraslado =
            await (b.select(b.movimientosInventario)
                  ..where((m) => m.idMovimiento.equals(traslado.idMovimiento)))
                .getSingle();
        expect(filaTraslado.fechaEliminacion != null, !servidor);
        if (!servidor) {
          final ordenos = await (b.select(
            b.ordenos,
          )..where((o) => o.idVaca.equals(id))).get();
          expect(ordenos.single.idFinca, origen);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
      skip: url == null,
      timeout: const Timeout(Duration(seconds: 45)),
    );
  }
}
