import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/configuracion/pantalla_acceso_servidor.dart';

void main() {
  testWidgets('solicita los datos de acceso y permite volver', (tester) async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PantallaAccesoServidor()),
      ),
    );
    await tester.tap(find.text('Guardar acceso'));
    await tester.pump();
    expect(find.text('Completa todos los campos.'), findsOneWidget);
    expect(find.text('Sincronizar animales'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(() async {
      container.dispose();
      await bd.close();
    });
  });
}
