import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/presentation/active_recall/pantalla_active_recall.dart';

void main() {
  testWidgets('exige selección antes de revelar y permite autoevaluarse', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: PantallaActiveRecall())),
    );
    await tester.tap(find.text('Protocolos de campo'));
    await tester.pump();
    expect(find.textContaining('Respuesta correcta:'), findsNothing);
    final ver = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Ver respuesta'),
    );
    expect(ver.onPressed, isNull);
    await tester.tap(find.text('A un veterinario'));
    await tester.pump();
    await tester.tap(find.text('Ver respuesta'));
    await tester.pump();
    expect(find.text('Respuesta correcta: A un veterinario'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Olvidado'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Olvidado'));
    await tester.tap(find.text('Olvidado'));
    await tester.pump();
    expect(find.text('Siguiente tarjeta'), findsOneWidget);
  });
}
