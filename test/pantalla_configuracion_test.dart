import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/formulario_animal_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/configuracion/pantalla_configuracion.dart';

Future<void> esperar(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 3),
  );
}

void main() {
  testWidgets('registra finca y responsable desde la interfaz', (tester) async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: PantallaConfiguracion()),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre de la finca *'),
      'La Esperanza',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Municipio *'),
      'Tarija',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar finca'));
    await esperar(tester);
    expect(find.text('Finca guardada.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre *'),
      'Ana',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido *'),
      'Pérez',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar responsable'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Guardar responsable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar responsable'));
    await esperar(tester);
    expect(find.text('Responsable guardado.'), findsOneWidget);
    await tester.runAsync(() async {
      expect(
        (await c.read(fincasFormularioProvider).listar()).single.nombre,
        'La Esperanza',
      );
      expect(
        (await c.read(usuariosFormularioProvider).listar()).single.nombre,
        'Ana',
      );
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(() async {
      c.dispose();
      await bd.close();
    });
  });
}
