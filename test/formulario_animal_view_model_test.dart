import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_event.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/formulario_animal_view_model.dart';

void main() {
  test('alta, duplicado y edición conservan las reglas y el efecto', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final ahora = DateTime.now().toUtc();
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: 'f',
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: ahora,
          ),
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: 'u',
            nombre: 'Ana',
            apellido: 'Pérez',
            estado: 'activo',
            rolGeneral: 'productor',
            fechaActualizacion: ahora,
          ),
        );
    final container = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    addTearDown(() async {
      container.dispose();
      await bd.close();
    });
    final lista = container.read(animalesViewModelProvider.notifier);
    await lista.onEvent(const CargarAnimales());
    final vm = container.read(formularioAnimalProvider.notifier);
    await vm.onEvent(const AbrirFormularioAnimal(null));
    expect(
      container.read(formularioAnimalProvider).fincas.single.nombre,
      'Finca',
    );
    await vm.onEvent(const GuardarFormularioAnimal());
    expect(
      container.read(formularioAnimalProvider).errores.keys,
      containsAll(['codigo', 'sexo', 'categoria', 'finca', 'usuario']),
    );
    for (final e in {
      'codigo': '001',
      'nombre': 'Luna',
      'sexo': 'hembra',
      'categoria': 'vaca',
      'finca': 'f',
      'usuario': 'u',
      'precision': 'exacta',
      'fecha': '31/02/2024',
    }.entries) {
      await vm.onEvent(CambiarValorFormulario(e.key, e.value));
    }
    await vm.onEvent(const GuardarFormularioAnimal());
    expect(
      container.read(formularioAnimalProvider).errores['fecha'],
      isNotNull,
    );
    await vm.onEvent(const CambiarValorFormulario('fecha', '01/01/2024'));
    await vm.onEvent(const GuardarFormularioAnimal());
    var estado = container.read(formularioAnimalProvider);
    expect(estado.efectoGuardado, greaterThan(0));
    await vm.onEvent(ConsumirGuardadoAnimal(estado.efectoGuardado));
    expect(container.read(formularioAnimalProvider).efectoGuardado, 0);
    final animales = await container.read(repositorioAnimalesProvider).listar();
    expect(animales.single.nombre, 'Luna');
    await vm.onEvent(const AbrirFormularioAnimal(null));
    for (final e in {
      'codigo': '001',
      'sexo': 'hembra',
      'categoria': 'vaca',
      'finca': 'f',
      'usuario': 'u',
    }.entries) {
      await vm.onEvent(CambiarValorFormulario(e.key, e.value));
    }
    await vm.onEvent(const GuardarFormularioAnimal());
    estado = container.read(formularioAnimalProvider);
    expect(estado.errorGeneral, contains('código'));
    expect(estado.efectoGuardado, 0);
    await vm.onEvent(
      AbrirFormularioAnimal(AnimalPresentacion.desdeAnimal(animales.single)),
    );
    expect(
      container.read(formularioAnimalProvider).campos['fecha'],
      '01/01/2024',
    );
    await vm.onEvent(const CambiarValorFormulario('nombre', 'Luna editada'));
    await vm.onEvent(const GuardarFormularioAnimal());
    expect(
      container.read(formularioAnimalProvider).efectoGuardado,
      greaterThan(0),
    );
    expect(
      (await container.read(repositorioAnimalesProvider).listar())
          .single
          .nombre,
      'Luna editada',
    );
  });
}
