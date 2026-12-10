import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/error_repositorio.dart';

const _idFinca = '70000000-0000-4000-8000-000000000001';
const _idUsuario = '70000000-0000-4000-8000-000000000002';
const _idJornada = '70000000-0000-4000-8000-000000000003';
final _fechaRegistro = DateTime.utc(2026, 12, 9, 19);

void main() {
  late BaseDeDatos bd;
  late RepositorioAnimalesDrift animales;
  late RepositorioAtencionesDrift atenciones;

  setUp(() async {
    bd = BaseDeDatos(NativeDatabase.memory());
    animales = RepositorioAnimalesDrift(bd, ahora: () => _fechaRegistro);
    atenciones = RepositorioAtencionesDrift(bd);

    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: _idFinca,
            nombre: 'Finca de prueba',
            municipio: 'Tarija',
            fechaActualizacion: _fechaRegistro,
          ),
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: _idUsuario,
            nombre: 'Ana',
            apellido: 'Pérez',
            estado: 'activo',
            rolGeneral: 'ganadero',
            fechaActualizacion: _fechaRegistro,
          ),
        );
  });

  tearDown(() => bd.close());

  Future<String> inscribir(String codigo) async {
    final animal = await animales.registrarExistente(
      idFinca: _idFinca,
      idUsuarioResponsable: _idUsuario,
      codigoInterno: codigo,
      sexo: 'hembra',
      categoria: 'vaca',
      precisionFechaNacimiento: 'exacta',
      fechaNacimiento: DateTime.utc(2023, 1, 1),
    );
    return animal.idAnimal;
  }

  test(
    'registra la ficha y su alta inicial con la fecha de incorporación',
    () async {
      final idAnimal = await inscribir('V-001');
      final animal = await bd.select(bd.animales).getSingle();
      final movimiento = await bd.select(bd.movimientosInventario).getSingle();

      expect(animal.idAnimal, idAnimal);
      expect(animal.estadoSync, 'pendiente');
      expect(movimiento.idAnimal, idAnimal);
      expect(movimiento.tipoMovimiento, 'altaInicial');
      expect(movimiento.fechaMovimiento, _fechaRegistro);
      expect(movimiento.estadoSync, 'pendiente');
      expect(movimiento.idFincaOrigen, isNull);
      expect(movimiento.idFincaDestino, _idFinca);
      expect(movimiento.idUsuarioResponsable, _idUsuario);

      await expectLater(
        inscribir(' V-001 '),
        throwsA(
          isA<ErrorRepositorio>().having(
            (error) => error.codigo,
            'código',
            CodigoErrorRepositorio.codigoInternoDuplicado,
          ),
        ),
      );
      expect(await bd.select(bd.movimientosInventario).get(), hasLength(1));
    },
  );

  test('revierte la ficha cuando falla el movimiento inicial', () async {
    await bd.customStatement('''
      CREATE TEMP TRIGGER rechazar_movimiento
      BEFORE INSERT ON movimientos_inventario
      BEGIN
        SELECT RAISE(ABORT, 'Error de prueba');
      END
    ''');

    await expectLater(
      inscribir('V-002'),
      throwsA(
        isA<ErrorRepositorio>().having(
          (error) => error.codigo,
          'código',
          CodigoErrorRepositorio.persistencia,
        ),
      ),
    );
    expect(await bd.select(bd.animales).get(), isEmpty);
    expect(await bd.select(bd.movimientosInventario).get(), isEmpty);
  });

  test('separa historial y pendientes por su propia fecha', () async {
    final idAnimal = await inscribir('V-001');
    final idOtroAnimal = await inscribir('V-002');
    await bd
        .into(bd.jornadasSanitarias)
        .insert(
          JornadasSanitariasCompanion.insert(
            idJornada: _idJornada,
            idFinca: _idFinca,
            idUsuarioResponsable: _idUsuario,
            tipoAtencion: 'vacunación',
            fechaJornada: _fechaRegistro,
            fechaActualizacion: _fechaRegistro,
          ),
        );
    final fechaEnRango = DateTime.parse('2026-12-09T10:00:00-04:00');
    final fechaFuera = DateTime.utc(2026, 12, 15, 14);
    final idRealizada = '70000000-0000-4000-8000-000000000004';
    final idPendiente = '70000000-0000-4000-8000-000000000005';
    final idSinFecha = '70000000-0000-4000-8000-000000000006';

    Future<void> agregar(
      String id, {
      String? propietario,
      DateTime? realizacion,
      DateTime? proxima,
      bool eliminada = false,
    }) async {
      await bd
          .into(bd.atencionesAnimal)
          .insert(
            AtencionesAnimalCompanion.insert(
              idAtencion: id,
              idJornada: _idJornada,
              idAnimal: propietario ?? idAnimal,
              estadoAtencion: realizacion == null ? 'pendiente' : 'realizada',
              fechaRealizacion: Value(realizacion),
              fechaProximaIndicada: Value(proxima),
              fechaActualizacion: _fechaRegistro,
              fechaEliminacion: Value(eliminada ? _fechaRegistro : null),
            ),
          );
    }

    await agregar(idRealizada, realizacion: fechaEnRango, proxima: fechaFuera);
    await agregar(idPendiente, proxima: fechaEnRango);
    await agregar(idSinFecha);
    await agregar(
      '70000000-0000-4000-8000-000000000007',
      realizacion: fechaFuera,
      proxima: fechaEnRango,
    );
    await agregar(
      '70000000-0000-4000-8000-000000000008',
      propietario: idOtroAnimal,
      proxima: fechaEnRango,
    );
    await agregar(
      '70000000-0000-4000-8000-000000000009',
      proxima: fechaEnRango,
      eliminada: true,
    );

    final realizadas = await atenciones.listarRealizadas(
      idAnimal: idAnimal,
      desde: fechaEnRango,
      hasta: fechaEnRango,
    );
    final pendientesFiltradas = await atenciones.listarPendientes(
      idAnimal: idAnimal,
      desde: fechaEnRango,
      hasta: fechaEnRango,
    );
    final pendientes = await atenciones.listarPendientes(idAnimal: idAnimal);
    final todas = await atenciones.listarPorAnimal(idAnimal);

    expect(realizadas.map((fila) => fila.idAtencion), [idRealizada]);
    expect(pendientesFiltradas.map((fila) => fila.idAtencion), [idPendiente]);
    expect(pendientes.map((fila) => fila.idAtencion), [
      idPendiente,
      idSinFecha,
    ]);
    expect(todas.map((fila) => fila.idAtencion), contains(idSinFecha));
    expect(todas, hasLength(4));
  });
}
