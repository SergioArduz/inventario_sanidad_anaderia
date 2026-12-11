import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animal_presentacion.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_event.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/animales_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/detalle_animal_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/animales/formulario_animal_view_model.dart';
import 'package:inventario_sanidad_anaderia/presentation/configuracion/configuracion_view_model.dart';

void main() {
  test('configuración inicial crea datos reales y recarga opciones sin borrar la ficha', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [baseDeDatosProvider.overrideWithValue(bd)],
    );
    addTearDown(() async {
      c.dispose();
      await bd.close();
    });
    final config = c.read(configuracionProvider.notifier);
    final form = c.read(formularioAnimalProvider.notifier);
    await form.onEvent(const AbrirFormularioAnimal(null));
    await form.onEvent(const CambiarValorFormulario('codigo', 'A01'));
    await config.onEvent(const GuardarFinca());
    expect(c.read(configuracionProvider).errores['finca'], isNotNull);
    for (final e in {
      'finca': 'La Esperanza',
      'municipio': 'San Lorenzo',
      'nombre': 'Ana',
      'apellido': 'Pérez',
    }.entries) {
      await config.onEvent(CambiarDatoConfiguracion(e.key, e.value));
    }
    await config.onEvent(const GuardarFinca());
    await config.onEvent(const GuardarResponsable());
    await form.onEvent(const RecargarOpcionesAnimal());
    final estado = c.read(formularioAnimalProvider);
    expect(estado.campos['codigo'], 'A01');
    expect(estado.fincas.single.nombre, 'La Esperanza');
    expect(estado.usuarios.single.nombre, 'Ana Pérez');
  });

  test(
    'detalle consulta historial y baja exige solicitud, motivo y responsable',
    () async {
      final bd = BaseDeDatos(NativeDatabase.memory());
      final c = ProviderContainer(
        overrides: [baseDeDatosProvider.overrideWithValue(bd)],
      );
      addTearDown(() async {
        c.dispose();
        await bd.close();
      });
      final ahora = DateTime.now();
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
      final repo = c.read(repositorioAnimalesProvider);
      final animal = await repo.registrarIngreso(
        tipo: TipoIngresoAnimal.altaInicial,
        fechaIngreso: ahora.subtract(const Duration(days: 30)),
        idFinca: 'f',
        idUsuarioResponsable: 'u',
        codigoInterno: 'A01',
        nombre: 'Luna',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      final fecha = ahora.subtract(const Duration(days: 5));
      await bd
          .into(bd.jornadasSanitarias)
          .insert(
            JornadasSanitariasCompanion.insert(
              idJornada: 'j',
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              tipoAtencion: 'vacuna',
              fechaJornada: fecha,
              fechaActualizacion: ahora,
            ),
          );
      await bd
          .into(bd.atencionesAnimal)
          .insert(
            AtencionesAnimalCompanion.insert(
              idAtencion: 'at',
              idJornada: 'j',
              idAnimal: animal.idAnimal,
              estadoAtencion: 'realizada',
              fechaRealizacion: Value(fecha),
              fechaActualizacion: ahora,
            ),
          );
      await bd
          .into(bd.eventosReproductivos)
          .insert(
            EventosReproductivosCompanion.insert(
              idEvento: 'p',
              idHembra: animal.idAnimal,
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              tipoEvento: 'parto',
              fechaEvento: fecha,
              precisionFecha: 'exacta',
              fechaActualizacion: ahora,
            ),
          );
      await bd
          .into(bd.ordenos)
          .insert(
            OrdenosCompanion.insert(
              idOrdeno: 'o',
              idVaca: animal.idAnimal,
              idFinca: 'f',
              idUsuarioResponsable: 'u',
              fecha: fecha,
              turno: 'mañana',
              litros: 4.5,
              fechaActualizacion: ahora,
            ),
          );
      final lista = c.read(animalesViewModelProvider.notifier);
      await lista.onEvent(const CargarAnimales());
      final vm = c.read(detalleAnimalProvider.notifier);
      await vm.onEvent(
        AbrirDetalleAnimal(AnimalPresentacion.desdeAnimal(animal)),
      );
      expect(c.read(detalleAnimalProvider).nombreFinca, 'Finca');
      final historial = c.read(detalleAnimalProvider).historial;
      expect(historial['Movimientos'], hasLength(1));
      expect(historial['Atenciones']!.single, contains('vacuna'));
      expect(historial['Partos'], hasLength(1));
      expect(historial['Ordeños']!.single, contains('4.5 litros'));
      await vm.onEvent(const ConfirmarBajaDetalle());
      expect(await repo.listar(soloActivos: true), hasLength(1));
      await vm.onEvent(const SolicitarBajaDetalle());
      expect(
        c.read(animalesViewModelProvider).animalPendienteDeEliminar,
        isNotNull,
      );
      await vm.onEvent(const CancelarBajaDetalle());
      expect(
        c.read(animalesViewModelProvider).animalPendienteDeEliminar,
        isNull,
      );
      await vm.onEvent(const SolicitarBajaDetalle());
      await vm.onEvent(const ConfirmarBajaDetalle());
      expect(c.read(detalleAnimalProvider).errorBaja, contains('motivo'));
      await vm.onEvent(const CambiarTipoBaja('venta'));
      await vm.onEvent(const CambiarResponsableBaja('u'));
      await vm.onEvent(const ConfirmarBajaDetalle());
      expect(c.read(detalleAnimalProvider).efectoBaja, greaterThan(0));
      expect(await repo.listar(soloActivos: true), isEmpty);
      expect(await repo.obtener(animal.idAnimal), isNotNull);
      expect(
        await c
            .read(movimientosDetalleProvider)
            .listar(idAnimal: animal.idAnimal),
        hasLength(2),
      );
    },
  );
}
