import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'configuracion_view_model.dart';
import '../animales/animales_view_model.dart';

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
          StreamBuilder(
            stream: ref
                .read(baseDeDatosProvider)
                .customSelect(
                  '''SELECT f.id_finca, f.nombre AS finca, f.municipio,
                        u.nombre AS nombre, u.apellido, a.rol_en_finca
                 FROM fincas f
                 LEFT JOIN asignaciones_finca a ON a.id_finca = f.id_finca
                   AND a.fecha_eliminacion IS NULL AND a.estado = 'activo'
                 LEFT JOIN usuarios u ON u.id_usuario = a.id_usuario
                   AND u.fecha_eliminacion IS NULL AND u.estado = 'activo'
                 WHERE f.fecha_eliminacion IS NULL
                 ORDER BY f.nombre, u.nombre, u.apellido''',
                  readsFrom: {
                    ref.read(baseDeDatosProvider).fincas,
                    ref.read(baseDeDatosProvider).asignacionesFinca,
                    ref.read(baseDeDatosProvider).usuarios,
                  },
                )
                .watch(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('No se pudieron cargar las fincas.');
              }
              if (!snapshot.hasData) return const CircularProgressIndicator();
              final filas = snapshot.data!;
              if (filas.isEmpty) {
                return const Text('Aún no hay fincas registradas.');
              }
              final grupos = <String, List<dynamic>>{};
              for (final fila in filas) {
                grupos
                    .putIfAbsent(fila.read<String>('id_finca'), () => [])
                    .add(fila);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final grupo in grupos.values)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              grupo.first.read<String>('finca'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(grupo.first.read<String>('municipio')),
                            for (final fila in grupo)
                              if (fila.readNullable<String>('nombre') != null)
                                Text(
                                  '${fila.read<String>('nombre')} ${fila.read<String>('apellido')} · ${fila.read<String>('rol_en_finca')}',
                                ),
                            if (grupo.every(
                              (fila) =>
                                  fila.readNullable<String>('nombre') == null,
                            ))
                              const Text('Sin encargados activos'),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const Text(
            'Al terminar, vuelve al formulario del animal para elegir estos datos.',
          ),
        ],
      ),
    );
  }
}
