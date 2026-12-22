import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'animal_presentacion.dart';
import 'animales_view_model.dart';
import 'detalle_animal_view_model.dart';
import 'formulario_animal_view_model.dart' show fechaParaCampo;
import 'pantalla_registro_sanitario.dart';

class PantallaDetalleAnimal extends ConsumerStatefulWidget {
  const PantallaDetalleAnimal({super.key, required this.animal});
  final AnimalPresentacion animal;
  @override
  ConsumerState<PantallaDetalleAnimal> createState() =>
      _PantallaDetalleAnimalState();
}

class _PantallaDetalleAnimalState extends ConsumerState<PantallaDetalleAnimal> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(detalleAnimalProvider.notifier)
            .onEvent(AbrirDetalleAnimal(widget.animal));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final detalle = ref.watch(detalleAnimalProvider);
    final lista = ref.watch(animalesViewModelProvider);
    final vm = ref.read(detalleAnimalProvider.notifier);
    final pendiente =
        lista.animalPendienteDeEliminar?.idAnimal == widget.animal.idAnimal;
    ref.listen(detalleAnimalProvider, (previo, actual) {
      final id = actual.efectoBaja;
      if (id == 0 || id == previo?.efectoBaja) return;
      vm.onEvent(ConsumirEfectoBaja(id));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final mensajes = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        mensajes.showSnackBar(
          const SnackBar(content: Text('Baja registrada.')),
        );
      });
    });
    final coincide = detalle.animal?.idAnimal == widget.animal.idAnimal;
    final a = coincide ? detalle.animal! : widget.animal;
    return PopScope(
      canPop: !pendiente && !detalle.confirmando,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && pendiente && !detalle.confirmando) {
          vm.onEvent(const CancelarBajaDetalle());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detalle del animal')),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  a.nombre?.trim().isNotEmpty == true
                      ? a.nombre!
                      : a.codigoInterno,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text('Código: ${a.codigoInterno}'),
                if (coincide && detalle.nombreFinca.isNotEmpty)
                  Text('Finca: ${detalle.nombreFinca}'),
                Text(
                  'Arete: ${a.arete?.trim().isNotEmpty == true ? a.arete : 'No registrado'}',
                ),
                Text('Sexo: ${a.sexo}'),
                Text('Categoría: ${a.categoria}'),
                Text(
                  'Nacimiento: ${a.fechaNacimiento == null ? 'No registrado' : '${fechaParaCampo(a.fechaNacimiento)} (${a.precisionFechaNacimiento})'}',
                ),
                const SizedBox(height: 20),
                Text(
                  'Historial',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (!coincide || detalle.cargando)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (detalle.error != null) ...[
                  Text(detalle.error!),
                  TextButton(
                    onPressed: () => vm.onEvent(AbrirDetalleAnimal(a)),
                    child: const Text('Reintentar'),
                  ),
                ] else
                  for (final seccion in detalle.historial.entries)
                    _SeccionHistorial(
                      titulo: seccion.key,
                      registros: seccion.value,
                    ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: !coincide || lista.cargando ? null : () async {
                    final guardado = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => PantallaRegistroSanitario(animal: a)));
                    if (guardado == true && context.mounted) vm.onEvent(AbrirDetalleAnimal(a));
                  },
                  child: const Text('Registrar atención sanitaria'),
                ),
                OutlinedButton(
                  onPressed: !coincide || lista.cargando
                      ? null
                      : () => vm.onEvent(const SolicitarBajaDetalle()),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  child: const Text('Registrar baja'),
                ),
                const SizedBox(height: 20),
              ],
            ),
            if (pendiente) ...[
              const ModalBarrier(dismissible: false, color: Colors.black54),
              Center(
                child: Dialog(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Confirmar baja',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Se registrará una venta o muerte de ${a.nombre ?? a.codigoInterno}. Su historial se conservará. Se usará la fecha y hora actuales.',
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: detalle.tipo.isEmpty
                              ? null
                              : detalle.tipo,
                          decoration: const InputDecoration(
                            labelText: 'Motivo *',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'venta',
                              child: Text('Venta'),
                            ),
                            DropdownMenuItem(
                              value: 'muerte',
                              child: Text('Muerte'),
                            ),
                          ],
                          onChanged: detalle.confirmando
                              ? null
                              : (v) {
                                  if (v != null) vm.onEvent(CambiarTipoBaja(v));
                                },
                        ),
                        const SizedBox(height: 12),
                        if (detalle.cargandoResponsables)
                          const Center(child: CircularProgressIndicator())
                        else
                          DropdownButtonFormField<String>(
                            initialValue:
                                detalle.responsables.any(
                                  (u) => u.id == detalle.responsable,
                                )
                                ? detalle.responsable
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Responsable *',
                              border: OutlineInputBorder(),
                            ),
                            isExpanded: true,
                            items: [
                              for (final u in detalle.responsables)
                                DropdownMenuItem(
                                  value: u.id,
                                  child: Text(u.nombre),
                                ),
                            ],
                            onChanged: detalle.confirmando
                                ? null
                                : (v) {
                                    if (v != null) {
                                      vm.onEvent(CambiarResponsableBaja(v));
                                    }
                                  },
                          ),
                        if (!detalle.cargandoResponsables &&
                            detalle.responsables.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Registra un responsable activo antes de continuar.',
                            ),
                          ),
                        if (detalle.errorBaja != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              detalle.errorBaja!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed:
                              detalle.confirmando ||
                                  detalle.cargandoResponsables
                              ? null
                              : () => vm.onEvent(const ConfirmarBajaDetalle()),
                          child: Text(
                            detalle.confirmando
                                ? 'Guardando…'
                                : 'Confirmar baja',
                          ),
                        ),
                        TextButton(
                          onPressed: detalle.confirmando
                              ? null
                              : () => vm.onEvent(const CancelarBajaDetalle()),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SeccionHistorial extends StatelessWidget {
  const _SeccionHistorial({required this.titulo, required this.registros});
  final String titulo;
  final List<String> registros;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.titleMedium),
        if (registros.isEmpty)
          const Text('Sin registros.')
        else
          for (final registro in registros)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(registro),
            ),
      ],
    ),
  );
}
