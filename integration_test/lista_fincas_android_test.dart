import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_asignaciones_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_fincas_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_usuarios_drift.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/configuracion/pantalla_configuracion.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('muestra encargados asignados usando la base local', (
    tester,
  ) async {
    final bd = BaseDeDatos(NativeDatabase.memory());

    await tester.runAsync(() async {
      final finca = await RepositorioFincasDrift(bd).crear(
        Finca(
          idFinca: '',
          nombre: 'Finca Norte',
          municipio: 'Tarija',
          fechaActualizacion: DateTime.now(),
        ),
      );
      final usuario = await RepositorioUsuariosDrift(bd).crear(
        Usuario(
          idUsuario: '',
          nombre: 'Ana',
          apellido: 'Pérez',
          estado: 'activo',
          rolGeneral: 'productor',
          fechaActualizacion: DateTime.now(),
        ),
      );
      await RepositorioAsignacionesDrift(bd).crear(
        AsignacionFinca(
          idAsignacion: '',
          idFinca: finca.idFinca,
          idUsuario: usuario.idUsuario,
          rolEnFinca: 'encargado',
          fechaAsignacion: DateTime.now(),
          estado: 'activo',
          fechaActualizacion: DateTime.now(),
        ),
      );
    });
    final container = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PantallaConfiguracion()),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Finca Norte'), findsOneWidget);
    expect(find.text('Ana Pérez · encargado'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(bd.close);
  });
}
