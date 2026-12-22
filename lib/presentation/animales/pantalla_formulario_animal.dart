import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../configuracion/pantalla_configuracion.dart';
import 'animal_presentacion.dart';
import 'formulario_animal_view_model.dart';

class PantallaFormularioAnimal extends ConsumerStatefulWidget {
  const PantallaFormularioAnimal({super.key, this.animal});
  final AnimalPresentacion? animal;
  @override
  ConsumerState<PantallaFormularioAnimal> createState() =>
      _PantallaFormularioAnimalState();
}

class _PantallaFormularioAnimalState
    extends ConsumerState<PantallaFormularioAnimal> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(formularioAnimalProvider.notifier)
            .onEvent(AbrirFormularioAnimal(widget.animal));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(formularioAnimalProvider);
    final vm = ref.read(formularioAnimalProvider.notifier);
    ref.listen(formularioAnimalProvider, (anterior, actual) {
      final id = actual.efectoGuardado;
      if (id != 0 && id != anterior?.efectoGuardado) {
        vm.onEvent(ConsumirGuardadoAnimal(id));
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Animal guardado.')));
      }
    });
    if (estado.cargando || estado.campos.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Animal')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    Widget campo(
      String id,
      String etiqueta, {
      String? ayuda,
      TextInputType? teclado,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey('${estado.revision}-$id'),
        initialValue: estado.campos[id],
        enabled: !estado.guardando,
        keyboardType: teclado,
        decoration: InputDecoration(
          labelText: etiqueta,
          helperText: ayuda,
          errorText: estado.errores[id],
          border: const OutlineInputBorder(),
        ),
        onChanged: (valor) => vm.onEvent(CambiarValorFormulario(id, valor)),
      ),
    );
    Widget opciones(
      String id,
      String etiqueta,
      List<OpcionFormulario> valores,
    ) {
      final valor = estado.campos[id];
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DropdownButtonFormField<String>(
          key: ValueKey('${estado.revision}-$id'),
          initialValue: valores.any((o) => o.id == valor) ? valor : null,
          decoration: InputDecoration(
            labelText: etiqueta,
            errorText: estado.errores[id],
            border: const OutlineInputBorder(),
          ),
          isExpanded: true,
          items: valores
              .map((o) => DropdownMenuItem(value: o.id, child: Text(o.nombre)))
              .toList(),
          onChanged: estado.guardando
              ? null
              : (valor) {
                  if (valor != null) {
                    vm.onEvent(CambiarValorFormulario(id, valor));
                  }
                },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.animal == null ? 'Registrar animal' : 'Editar animal',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.animal == null) ...[
            if (estado.fincas.isEmpty || estado.usuarios.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Para registrar un animal necesitas una finca y un responsable activo registrados previamente.',
                ),
              ),
            OutlinedButton(
              onPressed: estado.guardando
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PantallaConfiguracion(),
                        ),
                      );
                      if (context.mounted) {
                        vm.onEvent(const RecargarOpcionesAnimal());
                      }
                    },
              child: const Text('Registrar finca o responsable'),
            ),
            const SizedBox(height: 16),
            opciones('finca', 'Finca *', estado.fincas),
            opciones('usuario', 'Responsable *', estado.usuarios),
          ],
          campo('codigo', 'Código interno *'),
          campo('nombre', 'Nombre'),
          campo('arete', 'Arete'),
          campo('sexo', 'Sexo *', ayuda: 'Por ejemplo: hembra o macho'),
          campo(
            'categoria',
            'Categoría *',
            ayuda: 'Por ejemplo: vaca o ternero',
          ),
          opciones('precision', 'Fecha de nacimiento *', const [
            OpcionFormulario('desconocida', 'No se conoce'),
            OpcionFormulario('exacta', 'Fecha exacta'),
            OpcionFormulario('aproximada', 'Fecha aproximada'),
          ]),
          campo(
            'fecha',
            'Fecha de nacimiento',
            ayuda: 'dd/MM/aaaa',
            teclado: TextInputType.datetime,
          ),
          if (estado.errorGeneral != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                estado.errorGeneral!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: estado.guardando
                ? null
                : () => vm.onEvent(const GuardarFormularioAnimal()),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
            child: Text(estado.guardando ? 'Guardando…' : 'Guardar animal'),
          ),
        ],
      ),
    );
  }
}
