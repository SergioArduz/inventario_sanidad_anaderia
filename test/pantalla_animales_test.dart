import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:drift/native.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_sanidad_anaderia/main.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizacion_automatica.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

import 'animales_view_model_test.dart' show RepositorioFalso;

class RepositorioPantalla extends RepositorioFalso {
  @override
  Stream<List<Animal>> observar({String? busqueda, bool soloActivos = false}) =>
      Stream.multi((emisor) {
        if (error != null) {
          emisor.addError(error!);
          return;
        }
        final texto = (busqueda ?? '').toLowerCase();
        emisor.add(
          registros
              .where(
                (a) => [
                  a.codigoInterno,
                  a.nombre ?? '',
                  a.arete ?? '',
                ].any((valor) => valor.toLowerCase().contains(texto)),
              )
              .toList(),
        );
      });
}

void main() {
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.windows);
  tearDown(() => debugDefaultTargetPlatformOverride = null);
  testWidgets('lista y contador reaccionan a altas, búsqueda y bajas', (
    tester,
  ) async {
    final repo = RepositorioFalso();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sincronizacionAutomaticaProvider.overrideWith((ref) {
            final servicio = SincronizacionAutomatica(
              ref.read(baseDeDatosProvider),
              conexion: const Stream.empty(),
            );
            ref.onDispose(servicio.dispose);
            return servicio;
          }),
          repositorioAnimalesProvider.overrideWithValue(repo),
          baseDeDatosProvider.overrideWith((ref) {
            final db = BaseDeDatos(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const MainApp(),
      ),
    );
    await tester.tap(find.text('Ver animales'));
    await tester.pumpAndSettle();
    expect(find.text('Sincronizar animales'), findsNothing);
    expect(find.text('Animales encontrados: 0'), findsOneWidget);

    Animal animal(String id, String nombre) => Animal(
      idAnimal: id,
      idFincaActual: 'f',
      codigoInterno: id,
      nombre: nombre,
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'desconocida',
      fechaActualizacion: DateTime(2024),
    );

    repo.registros.addAll([animal('1', 'Luna'), animal('2', 'Sol')]);
    repo.cambios.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Animales encontrados: 2'), findsOneWidget);
    expect(find.text('Luna'), findsOneWidget);
    expect(find.text('Sol'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Luna');
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Animales encontrados: 1'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Card), matching: find.text('Luna')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(Card), matching: find.text('Sol')),
      findsNothing,
    );

    repo.bajas.add('1');
    repo.cambios.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Animales encontrados: 0'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Card), matching: find.text('Luna')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await repo.cambios.close();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('navega y busca por código, nombre y arete', (tester) async {
    final repo = RepositorioPantalla();
    repo.registros.add(
      Animal(
        idAnimal: '1',
        idFincaActual: 'f',
        codigoInterno: 'C-101',
        nombre: 'Luna',
        arete: 'A-22',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
        fechaActualizacion: DateTime(2024),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sincronizacionAutomaticaProvider.overrideWith((ref) {
            final servicio = SincronizacionAutomatica(
              ref.read(baseDeDatosProvider),
              conexion: const Stream.empty(),
            );
            ref.onDispose(servicio.dispose);
            return servicio;
          }),
          repositorioAnimalesProvider.overrideWithValue(repo),
          baseDeDatosProvider.overrideWith((ref) {
            final db = BaseDeDatos(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const MainApp(),
      ),
    );
    await tester.tap(find.text('Ver animales'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(
      find.descendant(of: find.byType(Card), matching: find.text('Luna')),
      findsOneWidget,
    );
    for (final texto in ['C-101', 'Luna', 'A-22']) {
      await tester.enterText(find.byType(TextFormField), texto);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 2),
      );
      expect(
        find.descendant(of: find.byType(Card), matching: find.text('Luna')),
        findsOneWidget,
      );
    }
    await tester.enterText(find.byType(TextFormField), 'inexistente');
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(
      find.text('No se encontraron animales para esta búsqueda.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await repo.cambios.close();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('muestra estado vacío y error con reintento', (tester) async {
    final repo = RepositorioPantalla();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sincronizacionAutomaticaProvider.overrideWith((ref) {
            final servicio = SincronizacionAutomatica(
              ref.read(baseDeDatosProvider),
              conexion: const Stream.empty(),
            );
            ref.onDispose(servicio.dispose);
            return servicio;
          }),
          repositorioAnimalesProvider.overrideWithValue(repo),
          baseDeDatosProvider.overrideWith((ref) {
            final db = BaseDeDatos(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const MainApp(),
      ),
    );
    await tester.tap(find.text('Ver animales'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(find.text('Aún no hay animales registrados.'), findsOneWidget);
    repo.error = Exception('detalle técnico');
    await tester.enterText(find.byType(TextFormField), 'x');
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(find.textContaining('No se pudo cargar'), findsOneWidget);
    expect(find.textContaining('detalle técnico'), findsNothing);
    repo.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(
      find.text('No se encontraron animales para esta búsqueda.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await repo.cambios.close();
    debugDefaultTargetPlatformOverride = null;
  });
}
