import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/main.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

import 'animales_view_model_test.dart' show RepositorioFalso;

void main() {
  testWidgets('cierra el diálogo de sincronización con el campo enfocado', (tester) async {
    final repo = RepositorioFalso();
    final db = BaseDeDatos(NativeDatabase.memory());
    await tester.pumpWidget(ProviderScope(overrides: [
      repositorioAnimalesProvider.overrideWithValue(repo),
      baseDeDatosProvider.overrideWithValue(db),
    ], child: const MainApp()));
    await tester.tap(find.text('Ver animales'));
    await tester.pumpAndSettle();
    for (final boton in ['Cancelar', 'Sincronizar']) {
      await tester.tap(find.text('Sincronizar animales'));
      await tester.pumpAndSettle();
      final texto = find.widgetWithText(TextField, 'URL de la API');
      await tester.enterText(texto, 'direccion-invalida');
      await tester.tap(find.text(boton).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Sincronizar animales'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
    await repo.cambios.close();
  });
}
