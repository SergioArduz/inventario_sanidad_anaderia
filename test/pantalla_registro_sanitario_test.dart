import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/pantalla_registro_sanitario.dart';

class _BindingReal extends LiveTestWidgetsFlutterBinding {}

void main() {
  _BindingReal().framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  testWidgets('registra una vacuna desde el formulario y conserva el producto', (tester) async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    final fecha = DateTime.now().subtract(const Duration(days: 1));
    await bd.into(bd.fincas).insert(FincasCompanion.insert(idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await bd.into(bd.usuarios).insert(UsuariosCompanion.insert(idUsuario: 'u', nombre: 'Ana', apellido: 'Pérez', estado: 'activo', rolGeneral: 'productor', fechaActualizacion: fecha));
    final animal = await RepositorioAnimalesDrift(bd, ahora: () => fecha).registrarExistente(idFinca: 'f', idUsuarioResponsable: 'u', codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida');
    await tester.pumpWidget(ProviderScope(overrides: [baseDeDatosProvider.overrideWithValue(bd)], child: MaterialApp(home: Builder(builder: (context) => FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PantallaRegistroSanitario(animal: AnimalPresentacion.desdeAnimal(animal)))), child: const Text('Abrir'))))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 30 && find.text('Ana Pérez').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Responsable').evaluate().isNotEmpty) break;
    }
    await tester.tap(find.text('Responsable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Pérez').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Producto, si corresponde'), 'Vacuna A');
    await tester.ensureVisible(find.text('Guardar atención'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar atención'));
    for (var i = 0; i < 60 && find.text('Registrar atención').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Abrir'), findsOneWidget);
    final atenciones = await RepositorioAtencionesDrift(bd).listarRealizadas(idAnimal: animal.idAnimal);
    expect(atenciones.single.producto, 'Vacuna A');
    await tester.pumpWidget(const SizedBox.shrink());
  }, timeout: const Timeout(Duration(seconds: 30)));
}
