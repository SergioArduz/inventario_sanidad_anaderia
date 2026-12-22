import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_event.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/pantalla_animales.dart';

Future<void> avanzar(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 3),
  );
}

void main() {
  testWidgets(
    'detalle y diálogo de baja siguen el estado y permiten cancelar o confirmar',
    (tester) async {
      final bd = BaseDeDatos(NativeDatabase.memory());
      final c = ProviderContainer(
        overrides: [baseDeDatosProvider.overrideWithValue(bd)],
      );
      await tester.runAsync(() async {
        final fecha = DateTime.now().subtract(const Duration(days: 2));
        await bd
            .into(bd.fincas)
            .insert(
              FincasCompanion.insert(
                idFinca: 'f',
                nombre: 'Finca',
                municipio: 'Tarija',
                fechaActualizacion: fecha,
              ),
            );
        await bd
            .into(bd.usuarios)
            .insert(
              UsuariosCompanion.insert(
                idUsuario: 'u',
                nombre: 'Ana',
                apellido: 'Pérez',
                estado: 'activo',
                rolGeneral: 'productor',
                fechaActualizacion: fecha,
              ),
            );
        await c
            .read(repositorioAnimalesProvider)
            .registrarIngreso(
              tipo: TipoIngresoAnimal.altaInicial,
              fechaIngreso: fecha,
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              codigoInterno: 'A01',
              nombre: 'Luna',
              sexo: 'hembra',
              categoria: 'vaca',
              precisionFechaNacimiento: 'desconocida',
            );
        await c
            .read(animalesViewModelProvider.notifier)
            .onEvent(const CargarAnimales());
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: PantallaAnimales()),
        ),
      );
      await avanzar(tester);
      await tester.tap(find.text('Luna'));
      await avanzar(tester);
      expect(find.text('Detalle del animal'), findsOneWidget);
      expect(find.text('Movimientos'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Registrar baja'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Registrar baja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar baja'));
      await avanzar(tester);
      expect(find.text('Confirmar baja'), findsNWidgets(2));
      expect(
        c.read(animalesViewModelProvider).animalPendienteDeEliminar,
        isNotNull,
      );
      await tester.tap(find.text('Cancelar'));
      await avanzar(tester);
      expect(
        c.read(animalesViewModelProvider).animalPendienteDeEliminar,
        isNull,
      );
      await tester.ensureVisible(find.text('Registrar baja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar baja'));
      await avanzar(tester);
      await tester.tap(find.text('Motivo *'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      await tester.tap(find.text('Venta').last);
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      await tester.tap(find.text('Responsable *'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      await tester.tap(find.text('Ana Pérez').last);
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar baja'));
      await avanzar(tester);
      expect(find.text('Detalle del animal'), findsNothing);
      expect(find.text('Aún no hay animales registrados.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        c.dispose();
        await bd.close();
      });
    },
  );
}
