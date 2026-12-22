import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/pantalla_active_recall.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/active_recall_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

void main() {
  testWidgets('recuerdo libre, comparación vacía y autoevaluación', (
    tester,
  ) async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: PantallaActiveRecall()),
      ),
    );
    await tester.pump();
    expect(find.text('Registros del día'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Comparar con registros'),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'Cuidé a Luna.');
    await tester.pump();
    await tester.tap(find.text('Comparar con registros'));
    await tester.pump();
    await tester.runAsync(() async {
      for (
        var i = 0;
        i < 100 && c.read(activeRecallProvider).fase == FaseRecall.cargando;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 3),
    );
    expect(find.text('Cuidé a Luna.'), findsOneWidget);
    expect(find.text('Registros del día'), findsOneWidget);
    expect(
      find.text('No hay registros de este tipo para hoy.'),
      findsNWidgets(3),
    );
    await tester.scrollUntilVisible(
      find.text('Bien'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Bien'));
    await tester.pump();
    expect(find.text('Tu evaluación: Bien'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Iniciar otro repaso'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Iniciar otro repaso'));
    await tester.pump();
    expect(find.text('Registros del día'), findsNothing);
    expect(find.text('Cuidé a Luna.'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      c.dispose();
      await bd.close();
    });
  });
}
