import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_state.dart';
import 'animales_view_model.dart';
import 'pantalla_formulario_animal.dart';
import 'pantalla_detalle_animal.dart';

class PantallaAnimales extends ConsumerStatefulWidget {
  const PantallaAnimales({super.key});

  @override
  ConsumerState<PantallaAnimales> createState() => _PantallaAnimalesState();
}

class _PantallaAnimalesState extends ConsumerState<PantallaAnimales> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(animalesViewModelProvider.notifier)
            .onEvent(const CargarAnimales());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(animalesViewModelProvider);
    final vm = ref.read(animalesViewModelProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Animales')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const PantallaFormularioAnimal(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Registrar animal'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextFormField(
              initialValue: estado.busqueda,
              decoration: const InputDecoration(
                labelText: 'Buscar por código, nombre o arete',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (texto) => vm.onEvent(BuscarAnimales(texto)),
            ),
          ),
          Expanded(
            child: _ContenidoAnimales(
              estado: estado,
              verDetalle: (animal) {
                vm.onEvent(SeleccionarAnimal(animal.idAnimal));
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PantallaDetalleAnimal(animal: animal),
                  ),
                );
              },
              editar: (animal) {
                vm.onEvent(SeleccionarAnimal(animal.idAnimal));
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PantallaFormularioAnimal(animal: animal),
                  ),
                );
              },
              reintentar: () => vm.onEvent(const CargarAnimales()),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContenidoAnimales extends StatelessWidget {
  const _ContenidoAnimales({
    required this.estado,
    required this.reintentar,
    required this.editar,
    required this.verDetalle,
  });
  final AnimalesState estado;
  final VoidCallback reintentar;
  final void Function(AnimalPresentacion) editar;
  final void Function(AnimalPresentacion) verDetalle;

  @override
  Widget build(BuildContext context) {
    if (estado.cargando ||
        (!estado.observacionActiva && estado.error == null)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (estado.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No se pudo cargar la lista de animales. Inténtalo de nuevo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: reintentar,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (estado.animales.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            estado.busqueda.trim().isEmpty
                ? 'Aún no hay animales registrados.'
                : 'No se encontraron animales para esta búsqueda.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: estado.animales.length,
      itemBuilder: (context, index) => _FichaAnimal(
        animal: estado.animales[index],
        editar: () => editar(estado.animales[index]),
        verDetalle: () => verDetalle(estado.animales[index]),
      ),
    );
  }
}

class _FichaAnimal extends StatelessWidget {
  const _FichaAnimal({
    required this.animal,
    required this.editar,
    required this.verDetalle,
  });
  final AnimalPresentacion animal;
  final VoidCallback editar, verDetalle;

  @override
  Widget build(BuildContext context) {
    final nombre = animal.nombre?.trim();
    final arete = animal.arete?.trim();
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: verDetalle,
        title: Text(
          nombre == null || nombre.isEmpty ? animal.codigoInterno : nombre,
        ),
        trailing: TextButton(onPressed: editar, child: const Text('Editar')),
        subtitle: Text(
          'Código: ${animal.codigoInterno}${arete == null || arete.isEmpty ? '' : ' · Arete: $arete'}',
        ),
      ),
    );
  }
}
