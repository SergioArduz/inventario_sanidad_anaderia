import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Datos aislados de la simulación; nunca se escriben en el inventario real.
class ResultadoLotes {
  const ResultadoLotes(this.codigos, this.invalidos, this.promedioPeso);
  final List<String> codigos;
  final int invalidos;
  final double promedioPeso;
}

/// Función pura ejecutada en un isolate por compute en plataformas nativas.
ResultadoLotes generarLotes(int cantidad) {
  final codigos = <String>[];
  var invalidos = 0;
  var pesoTotal = 0.0;
  for (var i = 1; i <= cantidad; i++) {
    final codigo = i % 100 == 0 ? '' : 'SIM-${i.toString().padLeft(4, '0')}';
    final peso = i % 100 == 0 ? -1.0 : 100.0 + (i * 17 % 400);
    if (codigo.isEmpty || peso <= 0) {
      invalidos++;
      continue;
    }
    codigos.add(codigo);
    pesoTotal += peso;
  }
  return ResultadoLotes(
    codigos,
    invalidos,
    codigos.isEmpty ? 0 : pesoTotal / codigos.length,
  );
}

class EstadoSimulacion {
  EstadoSimulacion({
    this.procesando = false,
    this.fase = 'Listo para simular',
    List<String> animales = const [],
    this.total = 0,
    this.invalidos = 0,
    this.promedioPeso = 0,
    this.error,
  }) : animales = List.unmodifiable(animales);

  final bool procesando;
  final String fase;
  final List<String> animales;
  final int total, invalidos;
  final double promedioPeso;
  final String? error;
}

class ServicioSimulacion {
  ServicioSimulacion({
    this.cantidad = 3000,
    this.tamanoBloque = 100,
    this.pausa = const Duration(milliseconds: 110),
    Future<ResultadoLotes> Function(int)? calcular,
  }) : assert(cantidad >= 0),
       assert(tamanoBloque > 0),
       _calcular = calcular ?? _calcularEnIsolate;

  static Future<ResultadoLotes> _calcularEnIsolate(int cantidad) =>
      compute(generarLotes, cantidad);

  final int cantidad, tamanoBloque;
  final Duration pausa;
  final Future<ResultadoLotes> Function(int) _calcular;
  final _controlador = StreamController<EstadoSimulacion>.broadcast();
  bool _cerrado = false;
  bool _procesando = false;

  Stream<EstadoSimulacion> get estados => _controlador.stream;

  void _emitir(EstadoSimulacion estado) {
    if (!_cerrado) _controlador.add(estado);
  }

  Future<void> iniciar() async {
    if (_procesando || _cerrado) return;
    _procesando = true;
    _emitir(
      EstadoSimulacion(
        procesando: true,
        fase: 'Generando y validando registros…',
      ),
    );
    final incorporados = <String>[];
    ResultadoLotes? resultado;
    try {
      final calculado = await _calcular(cantidad);
      resultado = calculado;
      if (_cerrado) return;
      for (
        var inicio = 0;
        inicio < calculado.codigos.length;
        inicio += tamanoBloque
      ) {
        final fin = (inicio + tamanoBloque).clamp(0, calculado.codigos.length);
        incorporados.addAll(calculado.codigos.sublist(inicio, fin));
        _emitir(
          EstadoSimulacion(
            procesando: true,
            fase: 'Incorporando registros de prueba',
            animales: incorporados,
            total: calculado.codigos.length,
            invalidos: calculado.invalidos,
            promedioPeso: calculado.promedioPeso,
          ),
        );
        await Future<void>.delayed(pausa);
        if (_cerrado) return;
      }
      _emitir(
        EstadoSimulacion(
          fase: 'Simulación completada',
          animales: incorporados,
          total: calculado.codigos.length,
          invalidos: calculado.invalidos,
          promedioPeso: calculado.promedioPeso,
        ),
      );
    } catch (_) {
      _emitir(
        EstadoSimulacion(
          fase: 'Simulación interrumpida',
          animales: incorporados,
          total: resultado?.codigos.length ?? 0,
          invalidos: resultado?.invalidos ?? 0,
          promedioPeso: resultado?.promedioPeso ?? 0,
          error: 'No se pudo completar la simulación. Inténtalo de nuevo.',
        ),
      );
    } finally {
      _procesando = false;
    }
  }

  void dispose() {
    if (_cerrado) return;
    _cerrado = true;
    unawaited(_controlador.close());
  }
}

class PantallaSimulacionLotes extends StatefulWidget {
  const PantallaSimulacionLotes({super.key, this.servicio});

  final ServicioSimulacion? servicio;

  @override
  State<PantallaSimulacionLotes> createState() =>
      _PantallaSimulacionLotesState();
}

class _PantallaSimulacionLotesState extends State<PantallaSimulacionLotes> {
  late final _servicio = widget.servicio ?? ServicioSimulacion();

  @override
  void dispose() {
    _servicio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Simulación de lotes')),
    body: StreamBuilder<EstadoSimulacion>(
      stream: _servicio.estados,
      initialData: EstadoSimulacion(),
      builder: (context, snapshot) {
        final estado = snapshot.requireData;
        return Column(
          children: [
            Flexible(
              flex: 2,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Datos de prueba en memoria; no modifican el inventario.',
                      ),
                      const _ControlRedSimulada(),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: estado.procesando ? null : _servicio.iniciar,
                        child: const Text(
                          'Simular procesamiento masivo de lotes',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(estado.fase),
                      if (estado.procesando)
                        LinearProgressIndicator(
                          value: estado.total == 0
                              ? null
                              : estado.animales.length / estado.total,
                        ),
                      Text(
                        'Animales simulados: ${estado.animales.length} / ${estado.total}',
                      ),
                      Text(
                        'Registros inválidos descartados: ${estado.invalidos}',
                      ),
                      if (estado.total > 0)
                        Text(
                          'Peso promedio válido: ${estado.promedioPeso.toStringAsFixed(1)} kg',
                        ),
                      if (estado.error != null) Text(estado.error!),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: estado.animales.length,
                itemBuilder: (context, index) =>
                    ListTile(title: Text(estado.animales[index])),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// Demostración aislada: no envía información a ningún servidor.
class _ControlRedSimulada extends StatefulWidget {
  const _ControlRedSimulada();

  @override
  State<_ControlRedSimulada> createState() => _ControlRedSimuladaState();
}

class _ControlRedSimuladaState extends State<_ControlRedSimulada> {
  bool _esperando = false;
  bool _fallo = false;
  String? _mensaje;

  Future<void> _solicitar({required bool simularTimeout}) async {
    if (_esperando) return;
    setState(() {
      _esperando = true;
      _fallo = false;
      _mensaje = null;
    });
    try {
      await Future<void>.delayed(
        Duration(milliseconds: simularTimeout ? 1500 : 200),
      ).timeout(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() => _mensaje = 'Reintento simulado completado.');
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _fallo = true;
        _mensaje =
            'Tiempo de espera agotado en la prueba de red. Inténtalo de nuevo.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fallo = true;
        _mensaje = 'No se pudo completar la prueba de red. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) setState(() => _esperando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton(
        onPressed: _esperando ? null : () => _solicitar(simularTimeout: true),
        child: const Text('Simular timeout de red'),
      ),
      if (_esperando) const Text('Probando conexión simulada…'),
      if (_mensaje != null) Text(_mensaje!),
      if (_fallo)
        TextButton(
          onPressed: _esperando
              ? null
              : () => _solicitar(simularTimeout: false),
          child: const Text('Reintentar'),
        ),
    ],
  );
}
