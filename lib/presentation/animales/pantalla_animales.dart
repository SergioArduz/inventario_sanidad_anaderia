import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/sincronizador_relacional.dart';
import '../../data/sync/resolver_conflicto_animal.dart';
import '../../domain/repositorios/error_repositorio.dart';
import 'dialogo_conflicto_animal.dart';
import 'animal_presentacion.dart';
import 'animales_event.dart';
import 'animales_state.dart';
import 'animales_view_model.dart';
import 'pantalla_formulario_animal.dart';
import 'pantalla_detalle_animal.dart';
import 'simulacion_lotes.dart';

class PantallaAnimales extends ConsumerStatefulWidget {
  const PantallaAnimales({super.key});

  @override
  ConsumerState<PantallaAnimales> createState() => _PantallaAnimalesState();
}

class _PantallaAnimalesState extends ConsumerState<PantallaAnimales> {
  bool _sincronizando = false;
  String _finca = '';
  String _direccion = const String.fromEnvironment(
    'SYNC_URL',
    defaultValue: 'http://10.0.2.2:5050/api/sync/relacional',
  );

  Future<void> _revisarConflicto(AnimalPresentacion animal) async {
    final bd = ref.read(baseDeDatosProvider);
    final fila = await bd
        .customSelect(
          'SELECT version_remota, copia_remota FROM conflictos_animales WHERE id_animal = ?',
          variables: [Variable.withString(animal.idAnimal)],
        )
        .getSingleOrNull();
    if (fila == null || !mounted) return;
    final remoto = Map<String, Object?>.from(
      jsonDecode(fila.read<String>('copia_remota')) as Map,
    );
    final historial = await bd
        .customSelect(
          'SELECT movimientos FROM historial_remoto_conflicto WHERE id_animal = ?',
          variables: [Variable.withString(animal.idAnimal)],
        )
        .getSingleOrNull();
    final locales = await movimientosParaRevision(bd, animal.idAnimal);
    final remotos = historial == null
        ? <FilaSync>[]
        : decodificarFilas(historial.read<String>('movimientos'));
    final requiereHistorial =
        remoto['id_finca_actual'] != animal.idFincaActual ||
        remoto['is_deleted'] != (animal.fechaEliminacion != null) ||
        (historial != null && difierenMovimientos(locales, remotos));
    if (!mounted) return;
    if (requiereHistorial && historial == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sincroniza para recuperar el historial del servidor.'),
        ),
      );
      return;
    }
    final decision = await showDialog<Set<String>>(
      context: context,
      builder: (_) => DialogoConflictoAnimal(
        animal: animal,
        remoto: remoto,
        movimientosLocales: locales,
        movimientos: remotos,
        elegirHistorial: requiereHistorial,
      ),
    );
    if (decision == null) return;
    try {
      await resolverConflictoAnimal(
        bd,
        id: animal.idAnimal,
        version: fila.read<int>('version_remota'),
        copiaRemota: fila.read<String>('copia_remota'),
        fechaLocal: animal.fechaActualizacion,
        movimientosRevisados: locales,
        seleccion: decision,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (error) {
            ErrorRepositorio(:final mensaje) => mensaje,
            StateError(:final message) => message,
            _ => 'No se pudo resolver el conflicto. Revisa el historial y vuelve a intentarlo.',
          }),
        ),
      );
    }
  }

  Future<void> _sincronizar() async {
    final credenciales = await showDialog<(String, String, String)>(
      context: context,
      builder: (_) =>
          _DialogoSincronizacion(direccion: _direccion, finca: _finca),
    );
    if (credenciales == null || !mounted) return;
    final (url, token, finca) = credenciales;
    _direccion = url;
    _finca = finca;
    setState(() => _sincronizando = true);
    try {
      final resultado = await SincronizadorRelacional(
        ref.read(baseDeDatosProvider),
        url,
        token: token,
        finca: finca,
      ).sincronizar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sincronización terminada. Registros enviados: $resultado.',
          ),
        ),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo sincronizar. Comprueba la conexión, la dirección y los datos.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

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
          TextButton.icon(
            onPressed: _sincronizando ? null : _sincronizar,
            icon: const Icon(Icons.sync),
            label: Text(
              _sincronizando ? 'Sincronizando...' : 'Sincronizar animales',
            ),
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PantallaSimulacionLotes(),
              ),
            ),
            icon: const Icon(Icons.science_outlined),
            label: const Text('Simulación de lotes'),
          ),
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
          if (estado.observacionActiva &&
              estado.error == null &&
              !estado.cargando)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Animales encontrados: ${estado.animales.length}'),
              ),
            ),
          Expanded(
            child: _ContenidoAnimales(
              estado: estado,
              revisar: _revisarConflicto,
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

/// El controlador vive hasta que la ruta del diálogo termina su transición.
class _DialogoSincronizacion extends StatefulWidget {
  const _DialogoSincronizacion({required this.direccion, required this.finca});
  final String direccion;
  final String finca;

  @override
  State<_DialogoSincronizacion> createState() => _DialogoSincronizacionState();
}

class _DialogoSincronizacionState extends State<_DialogoSincronizacion> {
  late final TextEditingController _controlador;
  final _token = TextEditingController();
  late final TextEditingController _finca;

  @override
  void initState() {
    super.initState();
    _controlador = TextEditingController(text: widget.direccion);
    _finca = TextEditingController(text: widget.finca);
  }

  @override
  void dispose() {
    _controlador.dispose();
    _token.dispose();
    _finca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Sincronizar animales'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controlador,
          decoration: const InputDecoration(labelText: 'URL de la API'),
        ),
        TextField(
          controller: _finca,
          decoration: const InputDecoration(labelText: 'UUID de la finca'),
        ),
        TextField(
          controller: _token,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Clave de acceso'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (
          _controlador.text,
          _token.text,
          _finca.text,
        )),
        child: const Text('Sincronizar'),
      ),
    ],
  );
}

class _ContenidoAnimales extends StatelessWidget {
  const _ContenidoAnimales({
    required this.estado,
    required this.reintentar,
    required this.editar,
    required this.verDetalle,
    required this.revisar,
  });
  final AnimalesState estado;
  final VoidCallback reintentar;
  final void Function(AnimalPresentacion) editar;
  final void Function(AnimalPresentacion) revisar;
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
        revisar: () => revisar(estado.animales[index]),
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
    required this.revisar,
  });
  final AnimalPresentacion animal;
  final VoidCallback editar, verDetalle;
  final VoidCallback revisar;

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
        trailing: TextButton(
          onPressed: animal.estadoSync == 'enConflicto' ? revisar : editar,
          child: Text(
            animal.estadoSync == 'enConflicto' ? 'Revisar' : 'Editar',
          ),
        ),
        subtitle: Text(
          'Código: ${animal.codigoInterno}${arete == null || arete.isEmpty ? '' : ' · Arete: $arete'}\n${animal.estadoSync == 'sincronizado'
              ? '🟢 Sincronizado'
              : animal.estadoSync == 'enConflicto'
              ? '⚠️ Requiere revisión'
              : '🟡 Pendiente'}',
        ),
      ),
    );
  }
}
