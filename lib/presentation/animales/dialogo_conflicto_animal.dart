import 'package:material_ui/material_ui.dart';

import 'animal_presentacion.dart';

/// Devuelve los campos para los que se eligió la versión del servidor.
class DialogoConflictoAnimal extends StatefulWidget {
  const DialogoConflictoAnimal({
    super.key,
    required this.animal,
    required this.remoto,
    this.movimientos = const [],
    this.movimientosLocales = const [],
    this.elegirHistorial = false,
  });
  final AnimalPresentacion animal;
  final Map<String, Object?> remoto;
  final List<Map<String, Object?>> movimientos;
  final List<Map<String, Object?>> movimientosLocales;
  final bool elegirHistorial;

  @override
  State<DialogoConflictoAnimal> createState() => _DialogoConflictoAnimalState();
}

class _DialogoConflictoAnimalState extends State<DialogoConflictoAnimal> {
  final seleccion = <String>{};
  bool? historialServidor;

  @override
  Widget build(BuildContext context) {
    final a = widget.animal;
    final r = widget.remoto;
    final movimientosServidor = [...widget.movimientos]
      ..sort(
        (a, b) => (a['fecha_movimiento_ms'] as int? ?? 0).compareTo(
          b['fecha_movimiento_ms'] as int? ?? 0,
        ),
      );
    final fechaRemota = r['fecha_nacimiento_ms'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            r['fecha_nacimiento_ms'] as int,
            isUtc: true,
          );
    final campos = <(String, String, Object?, Object?)>[
      ('codigo_interno', 'Código', a.codigoInterno, r['codigo_interno']),
      ('nombre', 'Nombre', a.nombre, r['nombre']),
      ('arete', 'Arete', a.arete, r['arete']),
      ('sexo', 'Sexo', a.sexo, r['sexo']),
      ('categoria', 'Categoría', a.categoria, r['categoria']),
      (
        'nacimiento',
        'Nacimiento, precisión y parto',
        '${a.fechaNacimiento ?? '—'} / ${a.precisionFechaNacimiento} / ${a.idPartoOrigen ?? '—'}',
        '${fechaRemota ?? '—'} / ${r['precision_fecha_nacimiento']} / ${r['id_parto_origen'] ?? '—'}',
      ),
    ];
    return AlertDialog(
      title: const Text('Revisar cambios'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Elige la versión de cada campo. Las dos fichas se conservarán en el historial.',
              ),
              if (widget.movimientos.isNotEmpty ||
                  r['id_finca_actual'] != a.idFincaActual ||
                  r['is_deleted'] == true) ...[
                if (widget.elegirHistorial)
                  RadioGroup<bool>(
                    groupValue: historialServidor,
                    onChanged: (valor) =>
                        setState(() => historialServidor = valor),
                    child: Column(
                      children: [
                        RadioListTile<bool>(
                          value: false,
                          title: const Text(
                            'Conservar historial del dispositivo',
                          ),
                          subtitle: Text(
                            a.fechaEliminacion == null
                                ? 'Finca: ${a.idFincaActual}'
                                : 'Ingreso anulado',
                          ),
                        ),
                        RadioListTile<bool>(
                          value: true,
                          title: const Text('Conservar historial del servidor'),
                          subtitle: Text(
                            r['is_deleted'] == true
                                ? 'Ingreso anulado'
                                : 'Finca: ${r['id_finca_actual']}',
                          ),
                        ),
                      ],
                    ),
                  ),
                const Text('Movimientos en este dispositivo'),
                for (final m in widget.movimientosLocales) _movimiento(m),
                const Text('Movimientos del servidor'),
                for (final m in movimientosServidor) _movimiento(m),
              ],
              for (final (id, nombre, local, remoto) in campos)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Text(nombre, style: Theme.of(context).textTheme.titleSmall),
                    RadioGroup<bool>(
                      groupValue: seleccion.contains(id),
                      onChanged: (valor) => setState(() {
                        if (valor == true) {
                          seleccion.add(id);
                        } else {
                          seleccion.remove(id);
                        }
                      }),
                      child: Column(
                        children: [
                          RadioListTile<bool>(
                            title: Text('Mi cambio: ${local ?? '—'}'),
                            value: false,
                          ),
                          RadioListTile<bool>(
                            title: Text('Servidor: ${remoto ?? '—'}'),
                            value: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Después'),
        ),
        FilledButton(
          onPressed: widget.elegirHistorial && historialServidor == null
              ? null
              : () => Navigator.pop(context, {
                  ...seleccion,
                  if (historialServidor != null)
                    historialServidor! ? 'historial_remoto' : 'historial_local',
                }),
          child: const Text('Guardar selección'),
        ),
      ],
    );
  }

  Widget _movimiento(Map<String, Object?> m) {
    final ms = m['fecha_movimiento_ms'] as int?;
    final fecha = ms == null
        ? m['fecha_movimiento']
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    final anulado = m['is_deleted'] == true || m['fecha_eliminacion'] != null;
    return Text(
      '${m['tipo_movimiento']} · ${fecha ?? 'sin fecha'} · ${m['id_finca_origen'] ?? '—'} → ${m['id_finca_destino'] ?? '—'}${anulado ? ' · anulado' : ''}',
    );
  }
}
