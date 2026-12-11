import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/inicio/pantalla_inicio.dart';
import 'presentation/active_recall/pantalla_active_recall.dart';
import 'presentation/animales/pantalla_animales.dart';

void main() => runApp(const ProviderScope(child: MainApp()));

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mi ganado',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315B3B)),
      visualDensity: VisualDensity.standard,
    ),
    initialRoute: '/',
    routes: {
      '/': (_) => const PantallaInicio(),
      '/animales': (_) => const PantallaAnimales(),
      '/repaso': (_) => const PantallaActiveRecall(),
    },
  );
}
