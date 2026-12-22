import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/dialogo_conflicto_animal.dart';

void main() {
  testWidgets('muestra los dos historiales antes de la conciliación', (tester) async {
    final animal = AnimalPresentacion(idAnimal: 'a', idFincaActual: 'f1', codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida', fechaActualizacion: DateTime.utc(2025), estadoSync: 'enConflicto');
    final remoto = <String, Object?>{'id_finca_actual': 'f2', 'is_deleted': false, 'codigo_interno': 'A1', 'sexo': 'hembra', 'categoria': 'vaca', 'fecha_nacimiento_ms': null, 'precision_fecha_nacimiento': 'desconocida'};
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: DialogoConflictoAnimal(animal: animal, remoto: remoto, movimientosLocales: const [{'tipo_movimiento': 'venta', 'fecha_movimiento': '2025-01-02', 'id_finca_origen': 'f1', 'id_finca_destino': null, 'fecha_eliminacion': null}], movimientos: const [{'tipo_movimiento': 'traslado', 'fecha_movimiento_ms': 1735776000000, 'id_finca_origen': 'f1', 'id_finca_destino': 'f2', 'is_deleted': false}]))));
    expect(find.text('Movimientos en este dispositivo'), findsOneWidget);
    expect(find.text('Movimientos del servidor'), findsOneWidget);
    expect(find.textContaining('venta · 2025-01-02'), findsOneWidget);
    expect(find.textContaining('traslado ·'), findsOneWidget);
  });
  testWidgets('permite elegir el nombre remoto y conservar el arete local', (
    tester,
  ) async {
    Set<String>? resultado;
    final animal = AnimalPresentacion(
      idAnimal: 'a',
      idFincaActual: 'f',
      codigoInterno: 'A1',
      nombre: 'Local',
      arete: '42',
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'desconocida',
      fechaActualizacion: DateTime.utc(2025),
      estadoSync: 'enConflicto',
    );
    final remoto = <String, Object?>{
      'id_finca_actual': 'f',
      'is_deleted': false,
      'codigo_interno': 'A1',
      'nombre': 'Remoto',
      'arete': '99',
      'sexo': 'hembra',
      'categoria': 'vaca',
      'fecha_nacimiento_ms': null,
      'precision_fecha_nacimiento': 'desconocida',
      'id_parto_origen': null,
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              resultado = await showDialog<Set<String>>(
                context: context,
                builder: (_) =>
                    DialogoConflictoAnimal(animal: animal, remoto: remoto),
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Mi cambio: Local'), findsOneWidget);
    await tester.tap(find.text('Servidor: Remoto'));
    await tester.tap(find.text('Guardar selección'));
    await tester.pumpAndSettle();
    expect(resultado, {'nombre'});
  });
}
