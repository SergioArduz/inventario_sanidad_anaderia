import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:inventario_sanidad_anaderia/domain/models/modelos_ganaderos.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/error_repositorio.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_event.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_demo.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_state.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';

final _fecha = DateTime(2024);
const _datos = DatosAnimal(
  codigoInterno: '001',
  nombre: 'Luna',
  sexo: 'hembra',
  categoria: 'vaca',
  precisionFechaNacimiento: 'desconocida',
);

class RepositorioFalso implements RepositorioAnimales {
  final registros = <Animal>[];
  final bajas = <String>{};
  final cambios = StreamController<void>.broadcast(sync: true);
  Object? error;
  int numBajas = 0;
  Completer<void>? bloquearAlta;
  Completer<void>? bloquearObservacion;

  List<Animal> _filtrar(String? busqueda, bool soloActivos) {
    final texto = (busqueda ?? '').trim().toLowerCase();
    return registros
        .where(
          (a) =>
              (!soloActivos || !bajas.contains(a.idAnimal)) &&
              [
                a.codigoInterno,
                a.nombre ?? '',
                a.arete ?? '',
              ].any((campo) => campo.toLowerCase().contains(texto)),
        )
        .toList();
  }

  void _fallarSiCorresponde() {
    if (error != null) throw error!;
  }

  @override
  Stream<List<Animal>> observar({String? busqueda, bool soloActivos = false}) =>
      Stream.multi((emisor) {
        if (error != null) {
          emisor.addError(error!);
          emisor.close();
          return;
        }
        final sub = cambios.stream.listen(
          (_) => emisor.add(_filtrar(busqueda, soloActivos)),
          onError: emisor.addError,
          onDone: emisor.close,
        );
        var cancelado = false;
        emisor.onCancel = () async {
          cancelado = true;
          await sub.cancel();
        };
        final espera = bloquearObservacion;
        if (espera == null) {
          emisor.add(_filtrar(busqueda, soloActivos));
        } else {
          espera.future.then((_) {
            if (!cancelado) emisor.add(_filtrar(busqueda, soloActivos));
          });
        }
      });

  @override
  Future<List<Animal>> listar({
    String? busqueda,
    bool soloActivos = false,
  }) async => _filtrar(busqueda, soloActivos);
  @override
  Future<Animal?> obtener(String idAnimal) async =>
      registros.where((a) => a.idAnimal == idAnimal).firstOrNull;
  @override
  Future<Animal> actualizar(Animal animal) async {
    _fallarSiCorresponde();
    registros[registros.indexWhere((a) => a.idAnimal == animal.idAnimal)] =
        animal;
    cambios.add(null);
    return animal;
  }

  @override
  Future<Animal> registrarIngreso({
    required TipoIngresoAnimal tipo,
    required DateTime fechaIngreso,
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
    String? idPartoOrigen,
    String? observaciones,
  }) async {
    _fallarSiCorresponde();
    await bloquearAlta?.future;
    final animal = Animal(
      idAnimal: 'a${registros.length + 1}',
      idFincaActual: idFinca,
      codigoInterno: codigoInterno,
      nombre: nombre,
      arete: arete,
      sexo: sexo,
      categoria: categoria,
      precisionFechaNacimiento: precisionFechaNacimiento,
      fechaNacimiento: fechaNacimiento,
      idPartoOrigen: idPartoOrigen,
      fechaActualizacion: fechaIngreso,
    );
    registros.add(animal);
    cambios.add(null);
    return animal;
  }

  @override
  Future<void> registrarBaja({
    required String idAnimal,
    required String idUsuarioResponsable,
    required String tipoMovimiento,
    required DateTime fechaMovimiento,
    String? observaciones,
  }) async {
    _fallarSiCorresponde();
    numBajas++;
    bajas.add(idAnimal);
    cambios.add(null);
  }

  @override
  Future<Animal> registrarExistente({
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
  }) => registrarIngreso(
    tipo: TipoIngresoAnimal.altaInicial,
    fechaIngreso: _fecha,
    idFinca: idFinca,
    idUsuarioResponsable: idUsuarioResponsable,
    codigoInterno: codigoInterno,
    sexo: sexo,
    categoria: categoria,
    precisionFechaNacimiento: precisionFechaNacimiento,
    nombre: nombre,
    arete: arete,
    fechaNacimiento: fechaNacimiento,
  );
}

Future<void> _avanzar() => Future<void>.delayed(Duration.zero);

void main() {
  late RepositorioFalso repo;
  late ProviderContainer container;
  late AnimalesViewModel vm;
  late List<AnimalesState> estados;

  setUp(() {
    repo = RepositorioFalso();
    container = ProviderContainer(
      overrides: [repositorioAnimalesProvider.overrideWithValue(repo)],
    );
    estados = [];
    container.listen(
      animalesViewModelProvider,
      (_, siguiente) => estados.add(siguiente),
      fireImmediately: true,
    );
    vm = container.read(animalesViewModelProvider.notifier);
  });
  tearDown(() async {
    container.dispose();
    await repo.cambios.close();
  });

  Future<void> cargarYAgregar() async {
    await vm.onEvent(const CargarAnimales());
    await _avanzar();
    await vm.onEvent(
      AgregarAnimal(
        DatosIngresoAnimal(
          datos: _datos,
          tipo: TipoIngresoAnimal.altaInicial,
          fechaIngreso: _fecha,
          idFinca: 'f1',
          idUsuarioResponsable: 'u1',
        ),
      ),
    );
    await _avanzar();
  }

  test(
    'cargar emite carga y lista; agregar y editar se reflejan por el stream',
    () async {
      await cargarYAgregar();
      expect(estados.any((s) => s.cargando), isTrue);
      expect(estados.any((s) => !s.cargando && s.animales.isEmpty), isTrue);
      expect(estados.last.animales.single.nombre, 'Luna');
      estados.clear();
      await vm.onEvent(
        const EditarAnimal(
          'a1',
          DatosAnimal(
            codigoInterno: '001',
            nombre: 'Sol',
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
          ),
        ),
      );
      await _avanzar();
      expect(estados.first.cargando, isTrue);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.animales.single.nombre, 'Sol');
    },
  );

  test(
    'baja exige solicitud coincidente, permite cancelar y conserva la ficha',
    () async {
      await cargarYAgregar();
      ConfirmarEliminarAnimal confirmar(String id) => ConfirmarEliminarAnimal(
        id,
        idUsuarioResponsable: 'u1',
        tipoMovimiento: 'venta',
        fechaMovimiento: _fecha,
      );
      await vm.onEvent(confirmar('a1'));
      expect(repo.numBajas, 0);
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      expect(estados.last.animalPendienteDeEliminar?.idAnimal, 'a1');
      await vm.onEvent(confirmar('otro'));
      expect(repo.numBajas, 0);
      await vm.onEvent(const CancelarEliminacion());
      expect(estados.last.animalPendienteDeEliminar, isNull);
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      estados.clear();
      await vm.onEvent(confirmar('a1'));
      await _avanzar();
      expect(estados.first.cargando, isTrue);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.animalPendienteDeEliminar, isNull);
      expect(estados.last.animales, isEmpty);
      expect(repo.registros, hasLength(1));
      expect(repo.numBajas, 1);
    },
  );

  test('búsqueda cambia el stream y selección lee el resultado', () async {
    await cargarYAgregar();
    estados.clear();
    await vm.onEvent(const BuscarAnimales('ausente'));
    await _avanzar();
    expect(estados.first.cargando, isTrue);
    expect(estados.last.busqueda, 'ausente');
    expect(estados.last.animales, isEmpty);
    await vm.onEvent(const BuscarAnimales('Luna'));
    await _avanzar();
    await vm.onEvent(const SeleccionarAnimal('a1'));
    expect(estados.last.animalSeleccionado?.nombre, 'Luna');
  });

  test(
    'errores de dominio se muestran y errores inesperados no filtran detalles',
    () async {
      await cargarYAgregar();
      repo.error = const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Código duplicado.',
      );
      estados.clear();
      await vm.onEvent(const EditarAnimal('a1', _datos));
      expect(estados.first.cargando, isTrue);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.error, 'Código duplicado.');
      await vm.onEvent(const LimpiarError());
      expect(estados.last.error, isNull);
      repo.error = StateError('detalle interno');
      await vm.onEvent(const EditarAnimal('a1', _datos));
      expect(estados.last.error, isNot(contains('detalle interno')));
    },
  );

  test(
    'alta sin carga previa inicia la observación y emite la secuencia',
    () async {
      estados.clear();
      await vm.onEvent(
        AgregarAnimal(
          DatosIngresoAnimal(
            datos: _datos,
            tipo: TipoIngresoAnimal.altaInicial,
            fechaIngreso: _fecha,
            idFinca: 'f1',
            idUsuarioResponsable: 'u1',
          ),
        ),
      );
      await _avanzar();
      expect(estados.first.cargando, isTrue);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.observacionActiva, isTrue);
      expect(estados.last.animales.single.nombre, 'Luna');
    },
  );

  test(
    'la selección y la confirmación siguen cambios externos y búsqueda',
    () async {
      await cargarYAgregar();
      await vm.onEvent(const SeleccionarAnimal('a1'));
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      repo.registros.single.nombre = 'Nueva';
      repo.cambios.add(null);
      await _avanzar();
      expect(estados.last.animalSeleccionado?.nombre, 'Nueva');
      expect(estados.last.animalPendienteDeEliminar?.nombre, 'Nueva');
      repo.bajas.add('a1');
      repo.cambios.add(null);
      await _avanzar();
      expect(estados.last.animalSeleccionado, isNull);
      expect(estados.last.animalPendienteDeEliminar, isNull);
      repo.bajas.clear();
      repo.cambios.add(null);
      await _avanzar();
      await vm.onEvent(const SeleccionarAnimal('a1'));
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      await vm.onEvent(const BuscarAnimales('otra'));
      expect(estados.last.animalSeleccionado, isNull);
      expect(estados.last.animalPendienteDeEliminar, isNull);
    },
  );

  test(
    'un fallo del stream permite reintentar y vuelve a observar cambios',
    () async {
      await cargarYAgregar();
      repo.cambios.addError(StateError('detalle privado'));
      await _avanzar();
      expect(estados.last.observacionActiva, isFalse);
      expect(estados.last.error, isNot(contains('detalle privado')));
      await vm.onEvent(const CargarAnimales());
      await _avanzar();
      expect(estados.last.error, isNull);
      expect(estados.last.observacionActiva, isTrue);
      repo.registros.single.nombre = 'Recuperada';
      repo.cambios.add(null);
      await _avanzar();
      expect(estados.last.animales.single.nombre, 'Recuperada');
    },
  );

  test(
    'una escritura simultánea se rechaza con mensaje y no se ejecuta',
    () async {
      await vm.onEvent(const CargarAnimales());
      await _avanzar();
      repo.bloquearAlta = Completer<void>();
      final ingreso = AgregarAnimal(
        DatosIngresoAnimal(
          datos: _datos,
          tipo: TipoIngresoAnimal.altaInicial,
          fechaIngreso: _fecha,
          idFinca: 'f1',
          idUsuarioResponsable: 'u1',
        ),
      );
      final primera = vm.onEvent(ingreso);
      await _avanzar();
      await vm.onEvent(ingreso);
      expect(estados.last.error, contains('operación en curso'));
      expect(repo.registros, isEmpty);
      repo.bloquearAlta!.complete();
      await primera;
      await _avanzar();
      expect(repo.registros, hasLength(1));
      expect(estados.last.cargando, isFalse);
    },
  );

  test('cada campo del formulario se actualiza mediante un evento', () async {
    await vm.onEvent(
      const CambiarCampoAnimal(
        CampoFormularioAnimal.idUsuarioResponsable,
        'u1',
      ),
    );
    await vm.onEvent(
      const CambiarCampoAnimal(CampoFormularioAnimal.codigoInterno, '001'),
    );
    expect(estados.last.formulario.idUsuarioResponsable, 'u1');
    expect(estados.last.formulario.codigoInterno, '001');
  });

  test(
    'si falla la observación inicial no se escribe y se puede reintentar',
    () async {
      repo.error = const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el inventario.',
      );
      final ingreso = AgregarAnimal(
        DatosIngresoAnimal(
          datos: _datos,
          tipo: TipoIngresoAnimal.altaInicial,
          fechaIngreso: _fecha,
          idFinca: 'f1',
          idUsuarioResponsable: 'u1',
        ),
      );
      estados.clear();
      await vm.onEvent(ingreso);
      expect(estados.first.cargando, isTrue);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.error, 'No se pudo consultar el inventario.');
      expect(estados.last.observacionActiva, isFalse);
      expect(repo.registros, isEmpty);
      repo.error = null;
      await vm.onEvent(ingreso);
      await _avanzar();
      expect(estados.last.observacionActiva, isTrue);
      expect(estados.last.animales.single.idAnimal, 'a1');
    },
  );

  test(
    'la baja se invalida si cambia la búsqueda durante la espera del stream',
    () async {
      await cargarYAgregar();
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      repo.cambios.addError(StateError('fallo'));
      await _avanzar();
      repo.bloquearObservacion = Completer<void>();
      final confirmacion = vm.onEvent(
        ConfirmarEliminarAnimal(
          'a1',
          idUsuarioResponsable: 'u1',
          tipoMovimiento: 'venta',
          fechaMovimiento: _fecha,
        ),
      );
      await _avanzar();
      expect(estados.last.animalPendienteDeEliminar?.idAnimal, 'a1');
      final busqueda = vm.onEvent(const BuscarAnimales('ausente'));
      expect(estados.last.animalPendienteDeEliminar, isNull);
      repo.bloquearObservacion!.complete();
      await Future.wait([confirmacion, busqueda]);
      await _avanzar();
      expect(repo.numBajas, 0);
      expect(estados.last.cargando, isFalse);
      expect(estados.last.error, contains('confirmación de baja'));
    },
  );

  test(
    'las transiciones de carga, búsqueda y error mantienen su orden',
    () async {
      estados.clear();
      await vm.onEvent(const CargarAnimales());
      expect(
        estados
            .map((s) => (s.cargando, s.observacionActiva, s.busqueda))
            .toList(),
        [(true, false, ''), (false, true, '')],
      );
      estados.clear();
      await vm.onEvent(const BuscarAnimales('Luna'));
      expect(
        estados
            .map((s) => (s.cargando, s.observacionActiva, s.busqueda))
            .toList(),
        [(true, false, 'Luna'), (false, true, 'Luna')],
      );
      repo.error = const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'Error de consulta.',
      );
      estados.clear();
      await vm.onEvent(const CargarAnimales());
      expect(
        estados.map((s) => (s.cargando, s.observacionActiva, s.error)).toList(),
        [(true, false, null), (false, false, 'Error de consulta.')],
      );
    },
  );

  test(
    'alta, edición y baja emiten carga y luego reposo en ese orden',
    () async {
      List<bool> fases() =>
          estados.map((s) => s.cargando).fold(<bool>[], (fases, valor) {
            if (fases.isEmpty || fases.last != valor) fases.add(valor);
            return fases;
          });
      await vm.onEvent(const CargarAnimales());
      estados.clear();
      await vm.onEvent(
        AgregarAnimal(
          DatosIngresoAnimal(
            datos: _datos,
            tipo: TipoIngresoAnimal.altaInicial,
            fechaIngreso: _fecha,
            idFinca: 'f1',
            idUsuarioResponsable: 'u1',
          ),
        ),
      );
      await _avanzar();
      expect(fases(), [true, false]);
      expect(estados.last.animales.single.nombre, 'Luna');
      estados.clear();
      await vm.onEvent(
        const EditarAnimal(
          'a1',
          DatosAnimal(
            codigoInterno: '001',
            nombre: 'Sol',
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
          ),
        ),
      );
      await _avanzar();
      expect(fases(), [true, false]);
      expect(estados.last.animales.single.nombre, 'Sol');
      await vm.onEvent(const SolicitarEliminarAnimal('a1'));
      estados.clear();
      await vm.onEvent(
        ConfirmarEliminarAnimal(
          'a1',
          idUsuarioResponsable: 'u1',
          tipoMovimiento: 'venta',
          fechaMovimiento: _fecha,
        ),
      );
      await _avanzar();
      expect(fases(), [true, false]);
      expect(estados.last.animales, isEmpty);
      expect(estados.last.animalPendienteDeEliminar, isNull);
    },
  );

  test('una baja externa durante la espera invalida la confirmación', () async {
    await cargarYAgregar();
    await vm.onEvent(const SolicitarEliminarAnimal('a1'));
    repo.cambios.addError(StateError('fallo'));
    await _avanzar();
    repo.bloquearObservacion = Completer<void>();
    final confirmacion = vm.onEvent(
      ConfirmarEliminarAnimal(
        'a1',
        idUsuarioResponsable: 'u1',
        tipoMovimiento: 'venta',
        fechaMovimiento: _fecha,
      ),
    );
    await _avanzar();
    repo.bajas.add('a1');
    repo.bloquearObservacion!.complete();
    await confirmacion;
    expect(repo.numBajas, 0);
    expect(estados.last.animalPendienteDeEliminar, isNull);
    expect(estados.last.error, contains('confirmación de baja'));
  });

  testWidgets(
    'seleccionar carga la ficha y editar conserva los campos no cambiados',
    (tester) async {
      repo.registros.addAll([
        Animal(
          idAnimal: 'a1',
          idFincaActual: 'f1',
          codigoInterno: '001',
          nombre: 'Luna',
          arete: 'A1',
          sexo: 'hembra',
          categoria: 'vaca',
          precisionFechaNacimiento: 'desconocida',
          fechaActualizacion: _fecha,
        ),
        Animal(
          idAnimal: 'a2',
          idFincaActual: 'f1',
          codigoInterno: '002',
          nombre: 'Sol',
          arete: 'B2',
          sexo: 'hembra',
          categoria: 'ternera',
          precisionFechaNacimiento: 'exacta',
          fechaActualizacion: _fecha,
        ),
      ]);
      final carga = vm.onEvent(const CargarAnimales());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: AnimalesDemo()),
        ),
      );
      await tester.pumpAndSettle();
      await carga;
      final lista = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Luna'),
        300,
        scrollable: lista,
      );
      await tester.tap(find.text('Luna'));
      await tester.pumpAndSettle();
      final state = container.read(animalesViewModelProvider);
      expect(state.formulario.nombre, 'Luna');
      expect(state.formulario.arete, 'A1');
      final nombre = find.byKey(
        ValueKey((CampoFormularioAnimal.nombre, state.revisionFormulario)),
      );
      await tester.scrollUntilVisible(nombre, -300, scrollable: lista);
      await tester.enterText(nombre, 'Luna nueva');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      final guardar = find.text('Guardar cambios del seleccionado');
      await tester.scrollUntilVisible(guardar, 300, scrollable: lista);
      await tester.tap(guardar);
      await tester.pumpAndSettle();
      expect(repo.registros.first.nombre, 'Luna nueva');
      expect(repo.registros.first.arete, 'A1');
      expect(repo.registros.first.codigoInterno, '001');
      await tester.scrollUntilVisible(find.text('Sol'), 300, scrollable: lista);
      await tester.tap(find.text('Sol'));
      await tester.pumpAndSettle();
      final segundo = container.read(animalesViewModelProvider);
      expect(segundo.formulario.nombre, 'Sol');
      expect(segundo.formulario.arete, 'B2');
      expect(segundo.formulario.codigoInterno, '002');
      final campo = find.byKey(
        ValueKey((CampoFormularioAnimal.nombre, segundo.revisionFormulario)),
      );
      await tester.scrollUntilVisible(campo, -300, scrollable: lista);
      final editable = tester.widget<EditableText>(
        find.descendant(of: campo, matching: find.byType(EditableText)),
      );
      expect(editable.controller.text, 'Sol');
    },
  );

  testWidgets('la demostración envía los campos al estado y permite cargar', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AnimalesDemo()),
      ),
    );
    final responsable = find.byKey(
      const ValueKey((CampoFormularioAnimal.idUsuarioResponsable, 0)),
    );
    await tester.ensureVisible(responsable);
    await tester.enterText(responsable, 'u1');
    await tester.pump();
    expect(
      container.read(animalesViewModelProvider).formulario.idUsuarioResponsable,
      'u1',
    );
    tester.testTextInput.hide();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    final cargar = find.text('Cargar o reintentar');
    await tester.ensureVisible(cargar);
    await tester.tap(cargar);
    await tester.pumpAndSettle();
    expect(container.read(animalesViewModelProvider).observacionActiva, isTrue);
    expect(find.text('Actualizar observación'), findsOneWidget);
  });
}
