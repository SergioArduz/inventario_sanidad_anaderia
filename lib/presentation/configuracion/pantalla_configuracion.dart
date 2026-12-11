import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'configuracion_view_model.dart';

class PantallaConfiguracion extends ConsumerWidget {
  const PantallaConfiguracion({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(configuracionProvider);
    final vm = ref.read(configuracionProvider.notifier);
    ref.listen(configuracionProvider, (anterior, actual) {
      final texto = actual.mensaje ?? actual.error;
      if (texto != null && texto != (anterior?.mensaje ?? anterior?.error)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(texto)));
      }
    });
    Widget campo(String nombre, String etiqueta, int revision) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey('$nombre-$revision'),
        initialValue: estado.campos[nombre] ?? '',
        enabled: !estado.guardando,
        decoration: InputDecoration(
          labelText: etiqueta,
          errorText: estado.errores[nombre],
          border: const OutlineInputBorder(),
        ),
        onChanged: (v) => vm.onEvent(CambiarDatoConfiguracion(nombre, v)),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Fincas y responsables')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Registra los datos que usarás para identificar la finca y al responsable de los movimientos.',
          ),
          const SizedBox(height: 20),
          Text(
            'Registrar finca',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          campo('finca', 'Nombre de la finca *', estado.revisionFinca),
          campo('municipio', 'Municipio *', estado.revisionFinca),
          FilledButton(
            onPressed: estado.guardando
                ? null
                : () => vm.onEvent(const GuardarFinca()),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Guardar finca'),
          ),
          const SizedBox(height: 24),
          Text(
            'Registrar responsable',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          campo('nombre', 'Nombre *', estado.revisionUsuario),
          campo('apellido', 'Apellido *', estado.revisionUsuario),
          FilledButton(
            onPressed: estado.guardando
                ? null
                : () => vm.onEvent(const GuardarResponsable()),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Guardar responsable'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Al terminar, vuelve al formulario del animal para elegir estos datos.',
          ),
        ],
      ),
    );
  }
}
