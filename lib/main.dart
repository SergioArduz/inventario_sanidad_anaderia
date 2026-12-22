import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/inicio/pantalla_inicio.dart';
import 'data/sync/sincronizacion_automatica.dart';
import 'presentation/active_recall/pantalla_active_recall.dart';
import 'presentation/animales/pantalla_animales.dart';
import 'presentation/animales/animales_view_model.dart';

void main() => runApp(const ProviderScope(child: MainApp()));

class MainApp extends ConsumerStatefulWidget {
  const MainApp({super.key});

  @override
  ConsumerState<MainApp> createState() => _MainAppState();
}

class _MainAppState extends ConsumerState<MainApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _actualizar();
    ref.read(sincronizacionAutomaticaProvider).iniciar();
  }

  Future<void> _actualizar() async {
    try {
      final servicio = ref.read(recordatoriosSanitariosProvider);
      await servicio.inicializar();
      await servicio.reconciliar();
    } catch (e) {
      debugPrint('No se pudieron actualizar los recordatorios: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _actualizar();
      ref.read(sincronizacionAutomaticaProvider).intentar();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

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
