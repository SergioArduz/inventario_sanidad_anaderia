import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_event.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_state.dart';

void main() {
  final fecha = DateTime.utc(2026);
  Animal crearAnimal() => Animal(
    idAnimal: 'a1',
    idFincaActual: 'f1',
    codigoInterno: '001',
    nombre: 'Luna',
    sexo: 'hembra',
    categoria: 'vaca',
    precisionFechaNacimiento: 'desconocida',
    fechaActualizacion: fecha,
  );

  test(
    'el estado conserva una copia inmutable de la lista y de cada animal',
    () {
      final animal = crearAnimal();
      final ficha = AnimalPresentacion.desdeAnimal(animal);
      final lista = [ficha];
      final estado = AnimalesState(animales: lista, animalSeleccionado: ficha);
      animal.nombre = 'Modificado';
      lista.clear();
      expect(estado.animales.single.nombre, 'Luna');
      expect(estado.animalSeleccionado?.nombre, 'Luna');
      expect(() => estado.animales.clear(), throwsUnsupportedError);
      expect(() => estado.animales.add(ficha), throwsUnsupportedError);
    },
  );

  test('copyWith conserva o limpia campos anulables y compara por valor', () {
    final ficha = AnimalPresentacion.desdeAnimal(crearAnimal());
    final estado = AnimalesState(
      animales: [ficha],
      error: 'Error',
      animalSeleccionado: ficha,
      animalPendienteDeEliminar: ficha,
      activeRecall: const ActiveRecallState(tarjetaActual: 'tarjeta'),
    );
    final igual = estado.copyWith();
    expect(igual, estado);
    expect(igual.hashCode, estado.hashCode);
    final limpio = estado.copyWith(
      error: null,
      animalSeleccionado: null,
      animalPendienteDeEliminar: null,
      activeRecall: estado.activeRecall.copyWith(tarjetaActual: null),
    );
    expect(limpio.error, isNull);
    expect(limpio.animalSeleccionado, isNull);
    expect(limpio.animalPendienteDeEliminar, isNull);
    expect(limpio.activeRecall.tarjetaActual, isNull);
    expect(estado.error, 'Error');
  });

  test('los eventos se comparan por tipo y por contenido', () {
    expect(const BuscarAnimales('Luna'), const BuscarAnimales('Luna'));
    expect(const BuscarAnimales('Luna'), isNot(const BuscarAnimales('Sol')));
    expect(const CargarAnimales(), isNot(const LimpiarError()));
  });
}
