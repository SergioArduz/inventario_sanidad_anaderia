import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'active_recall_view_model.dart';

class PantallaActiveRecall extends ConsumerStatefulWidget {
  const PantallaActiveRecall({super.key});
  @override
  ConsumerState<PantallaActiveRecall> createState() =>
      _PantallaActiveRecallState();
}

class _PantallaActiveRecallState extends ConsumerState<PantallaActiveRecall> {
  final _controlador = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(activeRecallProvider.notifier)
            .onEvent(const ReiniciarRepaso());
      }
    });
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  String _fecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year.toString().padLeft(4, '0')}';
  String _hora(DateTime d) {
    final local = d.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(activeRecallProvider);
    final vm = ref.read(activeRecallProvider.notifier);
    final comparando =
        estado.fase == FaseRecall.comparacion ||
        estado.fase == FaseRecall.evaluada;
    Widget seccion(String titulo, List<RegistroJornada> registros) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          if (registros.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('No hay registros de este tipo para hoy.'),
            )
          else
            for (final r in registros)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${_hora(r.fecha)} · ${r.descripcion}'),
              ),
        ],
      ),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) vm.onEvent(const ReiniciarRepaso());
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Repaso de la jornada')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Jornada del ${_fecha(estado.fecha)}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              if (!comparando) ...[
                const Text(
                  'Anota lo que recuerdas de las actividades realizadas hoy. Después podrás compararlo con los registros guardados.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controlador,
                  enabled: estado.fase != FaseRecall.cargando,
                  minLines: 4,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Lo que recuerdo',
                    hintText: 'Escribe aquí tu recuerdo',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (texto) => vm.onEvent(ActualizarRecuerdo(texto)),
                ),
                if (estado.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      estado.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed:
                      estado.fase == FaseRecall.cargando ||
                          estado.recuerdo.trim().isEmpty
                      ? null
                      : () {
                          FocusScope.of(context).unfocus();
                          vm.onEvent(const CompararJornada());
                        },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  child: Text(
                    estado.fase == FaseRecall.cargando
                        ? 'Cargando registros…'
                        : estado.fase == FaseRecall.error
                        ? 'Reintentar comparación'
                        : 'Comparar con registros',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tu recuerdo no modifica los registros y solo se conserva durante este repaso.',
                ),
              ] else ...[
                Text(
                  'Lo que recordaste',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(estado.recuerdo),
                const SizedBox(height: 20),
                Text(
                  'Registros del día',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Text(
                  'Incluye animales activos e inactivos. Las atenciones se muestran según su fecha de realización.',
                ),
                seccion('Movimientos', estado.movimientos),
                seccion('Atenciones realizadas', estado.atenciones),
                seccion('Ordeños', estado.ordenos),
                const SizedBox(height: 24),
                if (estado.fase == FaseRecall.comparacion) ...[
                  Text(
                    'Evalúa tu recuerdo',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final opcion in const [
                    (ResultadoRecall.olvidado, 'Olvidado'),
                    (ResultadoRecall.bien, 'Bien'),
                    (ResultadoRecall.facil, 'Fácil'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton(
                        onPressed: () => vm.onEvent(EvaluarRecuerdo(opcion.$1)),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(opcion.$2),
                      ),
                    ),
                ] else ...[
                  Text(
                    'Tu evaluación: ${switch (estado.resultado) {
                      ResultadoRecall.olvidado => 'Olvidado',
                      ResultadoRecall.bien => 'Bien',
                      ResultadoRecall.facil => 'Fácil',
                      null => '',
                    }}',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      _controlador.clear();
                      vm.onEvent(const ReiniciarRepaso());
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 56),
                    ),
                    child: const Text('Iniciar otro repaso'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
