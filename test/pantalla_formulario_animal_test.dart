import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/pantalla_formulario_animal.dart';

void main() {
  testWidgets('editar muestra datos y errores del formulario', (tester) async {
    final animal = AnimalPresentacion(
      idAnimal: 'a',
      idFincaActual: 'f',
      codigoInterno: '001',
      nombre: 'Luna',
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: DateTime(2024, 1, 1),
      fechaActualizacion: DateTime(2024),
      estadoSync: 'pendiente',
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: PantallaFormularioAnimal(animal: animal)),
      ),
    );
    await tester.pump();
    expect(find.text('Editar animal'), findsOneWidget);
    expect(find.text('01/01/2024'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Código interno *'),
      '',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar animal'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Guardar animal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar animal'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Este campo es obligatorio.'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Este campo es obligatorio.'), findsOneWidget);
  });
}

