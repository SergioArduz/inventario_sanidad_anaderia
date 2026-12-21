import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/simulacion_lotes.dart';

void main() {
  testWidgets('el timeout muestra reintento y este se recupera', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaSimulacionLotes()));
    await tester.tap(find.text('Simular timeout de red'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Tiempo de espera agotado'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Reintento simulado completado.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('salir durante el cálculo no actualiza una pantalla cerrada', (
    tester,
  ) async {
    final calculo = Completer<ResultadoLotes>();
    final servicio = ServicioSimulacion(calcular: (_) => calculo.future);
    await tester.pumpWidget(
      MaterialApp(home: PantallaSimulacionLotes(servicio: servicio)),
    );
    await tester.tap(find.text('Simular procesamiento masivo de lotes'));
    await tester.pump();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Fuera'))),
    );
    calculo.complete(generarLotes(10));
    await tester.pump();
    expect(find.text('Fuera'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('salir durante el timeout no actualiza la pantalla cerrada', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaSimulacionLotes()));
    await tester.tap(find.text('Simular timeout de red'));
    await tester.pump();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Fuera'))),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('salir durante la incorporación detiene el flujo', (
    tester,
  ) async {
    final servicio = ServicioSimulacion(
      cantidad: 250,
      tamanoBloque: 10,
      pausa: const Duration(milliseconds: 100),
      calcular: (cantidad) async => generarLotes(cantidad),
    );
    await tester.pumpWidget(
      MaterialApp(home: PantallaSimulacionLotes(servicio: servicio)),
    );
    await tester.tap(find.text('Simular procesamiento masivo de lotes'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Animales simulados: 10 / 248'), findsOneWidget);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Fuera'))),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  test(
    'valida 3000 registros y calcula estadísticas sin incluir inválidos',
    () {
      final resultado = generarLotes(3000);
      expect(resultado.codigos, hasLength(2970));
      expect(resultado.invalidos, 30);
      expect(resultado.codigos, isNot(contains('SIM-0100')));
      expect(resultado.promedioPeso, greaterThan(0));
    },
  );

  test(
    'emite bloques progresivos y completa con resultados consistentes',
    () async {
      final servicio = ServicioSimulacion(
        cantidad: 250,
        tamanoBloque: 100,
        pausa: Duration.zero,
      );
      final estados = <EstadoSimulacion>[];
      final suscripcion = servicio.estados.listen(estados.add);
      await servicio.iniciar();
      await Future<void>.delayed(Duration.zero);
      expect(
        estados
            .where((e) => e.procesando && e.total > 0)
            .map((e) => e.animales.length),
        [100, 200, 248],
      );
      expect(estados.last.fase, 'Simulación completada');
      expect(estados.last.animales, hasLength(248));
      expect(estados.last.invalidos, 2);
      await suscripcion.cancel();
      servicio.dispose();
    },
  );

  test('cerrar durante el proceso evita emisiones posteriores', () async {
    final servicio = ServicioSimulacion(
      cantidad: 250,
      tamanoBloque: 10,
      pausa: const Duration(milliseconds: 20),
    );
    final estados = <EstadoSimulacion>[];
    final suscripcion = servicio.estados.listen(estados.add);
    final tarea = servicio.iniciar();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    servicio.dispose();
    final cantidad = estados.length;
    await tarea;
    expect(estados.length, cantidad);
    await suscripcion.cancel();
  });
}
