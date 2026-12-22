import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/repositorios/repositorio_animales.dart';
import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_view_model.dart';

/// Vista de demostración: todos sus cambios se envían como eventos.
class AnimalesDemo extends ConsumerWidget {
  const AnimalesDemo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(animalesViewModelProvider);
    final vm = ref.read(animalesViewModelProvider.notifier);
    final formulario = estado.formulario;
    final pendiente = estado.animalPendienteDeEliminar;
    final seleccionado = estado.animalSeleccionado;

    Widget campo(String etiqueta, CampoFormularioAnimal tipo, String valor) =>
        TextFormField(
          key: ValueKey((tipo, estado.revisionFormulario)),
          initialValue: valor,
          decoration: InputDecoration(labelText: etiqueta),
          onChanged: (texto) => vm.onEvent(CambiarCampoAnimal(tipo, texto)),
        );

    DatosAnimal datos({bool editar = false}) => DatosAnimal(
      codigoInterno: formulario.codigoInterno,
      nombre: formulario.nombre.isEmpty ? null : formulario.nombre,
      arete: formulario.arete.isEmpty ? null : formulario.arete,
      sexo: formulario.sexo,
      categoria: formulario.categoria,
      precisionFechaNacimiento: formulario.precisionFechaNacimiento,
      fechaNacimiento: editar ? seleccionado?.fechaNacimiento : null,
      idPartoOrigen: editar ? seleccionado?.idPartoOrigen : null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Demostración de animales')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            initialValue: estado.busqueda,
            decoration: const InputDecoration(
              labelText: 'Buscar por código, nombre o arete',
            ),
            onChanged: (texto) => vm.onEvent(BuscarAnimales(texto)),
          ),
          TextButton(
            onPressed: () => vm.onEvent(const CargarAnimales()),
            child: Text(
              estado.observacionActiva
                  ? 'Actualizar observación'
                  : 'Cargar o reintentar',
            ),
          ),
          if (estado.cargando) const LinearProgressIndicator(),
          if (estado.error case final error?)
            Row(
              children: [
                Expanded(child: Text(error)),
                TextButton(
                  onPressed: () => vm.onEvent(const LimpiarError()),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          campo(
            'ID de la finca',
            CampoFormularioAnimal.idFinca,
            formulario.idFinca,
          ),
          campo(
            'ID del responsable',
            CampoFormularioAnimal.idUsuarioResponsable,
            formulario.idUsuarioResponsable,
          ),
          campo(
            'Código interno',
            CampoFormularioAnimal.codigoInterno,
            formulario.codigoInterno,
          ),
          campo('Nombre', CampoFormularioAnimal.nombre, formulario.nombre),
          campo('Arete', CampoFormularioAnimal.arete, formulario.arete),
          campo('Sexo', CampoFormularioAnimal.sexo, formulario.sexo),
          campo(
            'Categoría',
            CampoFormularioAnimal.categoria,
            formulario.categoria,
          ),
          campo(
            'Precisión de fecha de nacimiento',
            CampoFormularioAnimal.precisionFechaNacimiento,
            formulario.precisionFechaNacimiento,
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: estado.cargando
                    ? null
                    : () => vm.onEvent(
                        AgregarAnimal(
                          DatosIngresoAnimal(
                            datos: datos(),
                            tipo: TipoIngresoAnimal.altaInicial,
                            fechaIngreso: DateTime.now(),
                            idFinca: formulario.idFinca,
                            idUsuarioResponsable:
                                formulario.idUsuarioResponsable,
                          ),
                        ),
                      ),
                child: const Text('Agregar animal existente'),
              ),
              TextButton(
                onPressed: estado.cargando || seleccionado == null
                    ? null
                    : () => vm.onEvent(
                        EditarAnimal(
                          seleccionado.idAnimal,
                          datos(editar: true),
                        ),
                      ),
                child: const Text('Guardar cambios del seleccionado'),
              ),
            ],
          ),
          if (seleccionado != null)
            Text(
              'Seleccionado: ${seleccionado.nombre ?? seleccionado.codigoInterno}.',
            ),
          if (pendiente != null) ...[
            Text(
              'Confirmar baja de ${pendiente.nombre ?? pendiente.codigoInterno}',
            ),
            Wrap(
              children: [
                for (final tipo in ['venta', 'muerte'])
                  TextButton(
                    onPressed: estado.cargando
                        ? null
                        : () => vm.onEvent(
                            ConfirmarEliminarAnimal(
                              pendiente.idAnimal,
                              idUsuarioResponsable:
                                  formulario.idUsuarioResponsable,
                              tipoMovimiento: tipo,
                              fechaMovimiento: DateTime.now(),
                            ),
                          ),
                    child: Text('Registrar $tipo ahora'),
                  ),
                TextButton(
                  onPressed: estado.cargando
                      ? null
                      : () => vm.onEvent(const CancelarEliminacion()),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ],
          for (final animal in estado.animales)
            ListTile(
              title: Text(animal.nombre ?? animal.codigoInterno),
              subtitle: Text(animal.codigoInterno),
              onTap: () => vm.onEvent(SeleccionarAnimal(animal.idAnimal)),
              trailing: TextButton(
                onPressed: estado.cargando
                    ? null
                    : () =>
                          vm.onEvent(SolicitarEliminarAnimal(animal.idAnimal)),
                child: const Text('Solicitar baja'),
              ),
            ),
        ],
      ),
    );
  }
}
