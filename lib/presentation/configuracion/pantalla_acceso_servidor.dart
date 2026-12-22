import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync/sincronizacion_automatica.dart';
import '../animales/animales_view_model.dart';

class PantallaAccesoServidor extends ConsumerStatefulWidget {
  const PantallaAccesoServidor({super.key});

  @override
  ConsumerState<PantallaAccesoServidor> createState() =>
      _PantallaAccesoServidorState();
}

class _PantallaAccesoServidorState
    extends ConsumerState<PantallaAccesoServidor> {
  final _url = TextEditingController(
    text: const String.fromEnvironment(
      'SYNC_URL',
      defaultValue: 'http://10.0.2.2:5050/api/sync/relacional',
    ),
  );
  final _finca = TextEditingController();
  final _clave = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _url.dispose();
    _finca.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_url.text.trim().isEmpty ||
        _finca.text.trim().isEmpty ||
        _clave.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa todos los campos.')),
      );
      return;
    }
    setState(() => _guardando = true);
    final servicio = ref.read(sincronizacionAutomaticaProvider);
    String mensaje;
    try {
      await servicio.configurar(_url.text, _clave.text, _finca.text);
      mensaje = 'Acceso guardado y sincronización completada.';
    } on FormatException catch (error) {
      mensaje = error.message;
    } catch (_) {
      mensaje =
          'Acceso guardado. Se reintentará la sincronización automáticamente.';
      unawaited(servicio.intentar());
    }
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Acceso al servidor')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FutureBuilder(
          future: ref.read(baseDeDatosProvider).customSelect('''
            SELECT 'Finca' AS tipo, nombre, id_finca AS id FROM fincas WHERE fecha_eliminacion IS NULL
            UNION ALL
            SELECT 'Responsable' AS tipo, nombre || ' ' || apellido AS nombre, id_usuario AS id
            FROM usuarios WHERE fecha_eliminacion IS NULL
            ORDER BY tipo, nombre
          ''').get(),
          builder: (context, snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final fila in snapshot.data ?? [])
                Text(
                  '${fila.read<String>('tipo')}: ${fila.read<String>('nombre')}\n${fila.read<String>('id')}',
                ),
            ],
          ),
        ),
        TextField(
          controller: _url,
          enabled: !_guardando,
          decoration: const InputDecoration(labelText: 'URL de la API'),
        ),
        TextField(
          controller: _finca,
          enabled: !_guardando,
          decoration: const InputDecoration(labelText: 'UUID de la finca'),
        ),
        TextField(
          controller: _clave,
          enabled: !_guardando,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Clave de acceso'),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar acceso'),
        ),
      ],
    ),
  );
}
