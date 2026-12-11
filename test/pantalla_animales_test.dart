import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_sanidad_anaderia/main.dart';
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
        overrides: [repositorioAnimalesProvider.overrideWithValue(repo)],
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
    await repo.cambios.close();
  });

  testWidgets('muestra estado vacío y error con reintento', (tester) async {
    final repo = RepositorioPantalla();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [repositorioAnimalesProvider.overrideWithValue(repo)],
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
    await repo.cambios.close();
  });
}
