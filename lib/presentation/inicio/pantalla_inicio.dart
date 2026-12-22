import 'package:material_ui/material_ui.dart';

import '../configuracion/pantalla_configuracion.dart';
import '../configuracion/pantalla_acceso_servidor.dart';

class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mi ganado')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '¿Qué deseas hacer?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/animales'),
          icon: const Icon(Icons.pets),
          label: const Text('Ver animales'),
          style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PantallaConfiguracion(),
            ),
          ),
          icon: const Icon(Icons.person_outline),
          label: const Text('Fincas y responsables'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PantallaAccesoServidor(),
            ),
          ),
          icon: const Icon(Icons.cloud_outlined),
          label: const Text('Configurar acceso al servidor'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/repaso'),
          icon: const Icon(Icons.school_outlined),
          label: const Text('Repaso de la jornada'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        ),
      ],
    ),
  );
}
