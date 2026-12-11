import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'active_recall_view_model.dart';

class PantallaActiveRecall extends ConsumerWidget {
  const PantallaActiveRecall({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(activeRecallProvider);
    final vm = ref.read(activeRecallProvider.notifier);
    return Theme(
      data: Theme.of(context).copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
      ),
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) vm.onEvent(const VolverInicioRecall());
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Repaso activo')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (estado.fase == FaseRecall.inicio) ...[
                  Text(
                    'Elige cómo repasar',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Recuerda la respuesta, compárala y marca cómo te fue.',
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () =>
                        vm.onEvent(const IniciarSesion(ModoRecall.protocolos)),
                    child: const Text('Protocolos de campo'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        vm.onEvent(const IniciarSesion(ModoRecall.miHato)),
                    child: const Text('Mi hato'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'El repaso se hace con información guardada en este dispositivo. El avance dura solo esta sesión.',
                  ),
                ] else if (estado.fase == FaseRecall.cargando) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  const Center(child: Text('Preparando el repaso…')),
                ] else if (estado.fase == FaseRecall.error) ...[
                  Text(estado.error ?? 'No se pudo preparar el repaso.'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => vm.onEvent(IniciarSesion(estado.modo!)),
                    child: const Text('Reintentar'),
                  ),
                  TextButton(
                    onPressed: () => vm.onEvent(const VolverInicioRecall()),
                    child: const Text('Elegir otro modo'),
                  ),
                ] else if (estado.fase == FaseRecall.resumen) ...[
                  Text(
                    'Resumen: ${estado.modo == ModoRecall.protocolos ? 'Protocolos de campo' : 'Mi hato'}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  if (estado.respondidas == 0)
                    const Text('No se evaluaron tarjetas en esta sesión.')
                  else
                    Text(
                      'Respuestas evaluadas: ${estado.respondidas}. Las repeticiones también se cuentan.',
                    ),
                  for (final categoria in estado.resumen.entries) ...[
                    const SizedBox(height: 16),
                    Text(
                      categoria.key,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Olvidado: ${categoria.value[ResultadoRecall.olvidado] ?? 0} · Bien: ${categoria.value[ResultadoRecall.bien] ?? 0} · Fácil: ${categoria.value[ResultadoRecall.facil] ?? 0}',
                    ),
                  ],
                  if (estado.avisos.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    for (final aviso in estado.avisos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(aviso),
                      ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => vm.onEvent(const VolverInicioRecall()),
                    child: const Text('Elegir otro modo'),
                  ),
                ] else ...[
                  Text(
                    estado.categoria ?? '',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    estado.pregunta ?? '',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  for (final opcion in estado.opciones)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton.icon(
                        onPressed: estado.fase == FaseRecall.pregunta
                            ? () => vm.onEvent(SeleccionarRespuesta(opcion))
                            : null,
                        icon: Icon(
                          estado.respuestaUsuario == opcion
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                        ),
                        label: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(opcion),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 56),
                          padding: const EdgeInsets.all(12),
                        ),
                      ),
                    ),
                  if (estado.fase == FaseRecall.pregunta)
                    FilledButton(
                      onPressed: estado.respuestaUsuario.trim().isEmpty
                          ? null
                          : () => vm.onEvent(const RevelarRespuesta()),
                      child: const Text('Ver respuesta'),
                    )
                  else ...[
                    const SizedBox(height: 12),
                    Text('Tu respuesta: ${estado.respuestaUsuario}'),
                    const SizedBox(height: 8),
                    Text(
                      'Respuesta correcta: ${estado.respuestaCorrecta}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text('Fuente: ${estado.fuente}'),
                    const SizedBox(height: 20),
                    if (estado.fase == FaseRecall.revelada) ...[
                      const Text('¿Cómo te fue?'),
                      const SizedBox(height: 8),
                      for (final entrada in const [
                        (ResultadoRecall.olvidado, 'Olvidado'),
                        (ResultadoRecall.bien, 'Bien'),
                        (ResultadoRecall.facil, 'Fácil'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: OutlinedButton(
                            onPressed: () =>
                                vm.onEvent(Autoevaluar(entrada.$1)),
                            child: Text(entrada.$2),
                          ),
                        ),
                    ] else
                      FilledButton(
                        onPressed: () => vm.onEvent(const SiguienteTarjeta()),
                        child: const Text('Siguiente tarjeta'),
                      ),
                  ],
                  if (estado.avisos.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    for (final aviso in estado.avisos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(aviso),
                      ),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => vm.onEvent(const TerminarSesion()),
                    child: const Text('Terminar sesión'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
