import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local/repositorios/registro_sanitario.dart';
import '../../domain/models/modelos_ganaderos.dart';
import 'animal_presentacion.dart';
import 'animales_view_model.dart';
import 'formulario_animal_view_model.dart';

class PantallaRegistroSanitario extends ConsumerStatefulWidget {
  const PantallaRegistroSanitario({super.key, required this.animal});
  final AnimalPresentacion animal;

  @override
  ConsumerState<PantallaRegistroSanitario> createState() =>
      _PantallaRegistroSanitarioState();
}

class _PantallaRegistroSanitarioState
    extends ConsumerState<PantallaRegistroSanitario> {
  final form = GlobalKey<FormState>();
  final producto = TextEditingController();
  final observaciones = TextEditingController();
  List<Usuario>? usuarios;
  String? responsable;
  String tipo = 'vacuna';
  DateTime fecha = DateTime.now();
  DateTime? proxima;
  bool guardando = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final resultado = await ref.read(usuariosFormularioProvider).listar();
      if (mounted) {
        setState(
          () =>
              usuarios = resultado.where((u) => u.estado == 'activo').toList(),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudieron cargar los responsables.');
      }
    }
  }

  @override
  void dispose() {
    producto.dispose();
    observaciones.dispose();
    super.dispose();
  }

  Future<void> _fecha({required bool pendiente}) async {
    final ahora = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: pendiente ? (proxima ?? ahora) : fecha,
      firstDate: DateTime(2000),
      lastDate: pendiente ? DateTime(2100) : ahora,
    );
    if (elegida != null && mounted) {
      setState(() {
        if (pendiente) {
          proxima = elegida;
        } else {
          fecha = elegida;
        }
      });
    }
  }

  Future<void> _guardar() async {
    if (!form.currentState!.validate() || guardando) return;
    setState(() {
      guardando = true;
      error = null;
    });
    try {
      await RegistroSanitario(ref.read(baseDeDatosProvider)).registrar(
        idAnimal: widget.animal.idAnimal,
        idFinca: widget.animal.idFincaActual,
        idResponsable: responsable!,
        tipo: tipo,
        fecha: fecha,
        proxima: proxima,
        producto: producto.text.trim().isEmpty ? null : producto.text.trim(),
        observaciones: observaciones.text.trim().isEmpty
            ? null
            : observaciones.text.trim(),
      );
      if (proxima != null) {
        var habilitado = false;
        try {
          final recordatorios = ref.read(recordatoriosSanitariosProvider);
          habilitado = await recordatorios.solicitarPermiso();
          if (habilitado) await recordatorios.reconciliar();
        } catch (_) {
          habilitado = false;
        }
        if (mounted && !habilitado) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Atención guardada. Activa las notificaciones para recibir recordatorios.',
              ),
            ),
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = 'No se pudo guardar la atención. Revisa las fechas y el historial del animal.',
        );
      }
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Registrar atención')),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: tipo,
            decoration: const InputDecoration(labelText: 'Tipo de atención'),
            items: const [
              DropdownMenuItem(value: 'vacuna', child: Text('Vacuna')),
              DropdownMenuItem(
                value: 'desparasitacion',
                child: Text('Desparasitación'),
              ),
              DropdownMenuItem(value: 'enfermedad', child: Text('Enfermedad')),
              DropdownMenuItem(
                value: 'tratamiento',
                child: Text('Tratamiento'),
              ),
            ],
            onChanged: guardando ? null : (v) => setState(() => tipo = v!),
          ),
          DropdownButtonFormField<String>(
            initialValue: responsable,
            decoration: const InputDecoration(labelText: 'Responsable'),
            items: [
              for (final u in usuarios ?? <Usuario>[])
                DropdownMenuItem(
                  value: u.idUsuario,
                  child: Text('${u.nombre} ${u.apellido}'),
                ),
            ],
            onChanged: guardando
                ? null
                : (v) => setState(() => responsable = v),
            validator: (v) => v == null ? 'Selecciona un responsable' : null,
          ),
          TextFormField(
            controller: producto,
            decoration: const InputDecoration(
              labelText: 'Producto, si corresponde',
            ),
          ),
          TextFormField(
            controller: observaciones,
            decoration: const InputDecoration(labelText: 'Observaciones'),
            maxLines: 3,
          ),
          TextButton(
            onPressed: guardando ? null : () => _fecha(pendiente: false),
            child: Text(
              'Fecha de atención: ${fecha.day}/${fecha.month}/${fecha.year}',
            ),
          ),
          TextButton(
            onPressed: guardando ? null : () => _fecha(pendiente: true),
            child: Text(
              proxima == null
                  ? 'Agregar próxima fecha indicada'
                  : 'Próxima fecha: ${proxima!.day}/${proxima!.month}/${proxima!.year}',
            ),
          ),
          if (proxima != null)
            TextButton(
              onPressed: guardando
                  ? null
                  : () => setState(() => proxima = null),
              child: const Text('Quitar próxima fecha'),
            ),
          if (error != null) Text(error!),
          FilledButton(
            onPressed: guardando || usuarios == null ? null : _guardar,
            child: Text(guardando ? 'Guardando…' : 'Guardar atención'),
          ),
        ],
      ),
    ),
  );
}
