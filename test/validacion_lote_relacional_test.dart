import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/validacion_lote_relacional.dart';

void main() {
  test('rechaza un lote que deja una actividad fuera del historial', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    final fecha = DateTime.utc(2025, 1, 2);
    await bd.into(bd.fincas).insert(FincasCompanion.insert(
      idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await bd.into(bd.usuarios).insert(UsuariosCompanion.insert(
      idUsuario: 'u', nombre: 'Ana', apellido: 'Perez', estado: 'activo',
      rolGeneral: 'productor', fechaActualizacion: fecha));
    final animal = await RepositorioAnimalesDrift(bd, ahora: () => fecha)
      .registrarExistente(idFinca: 'f', idUsuarioResponsable: 'u',
        codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida');
    await validarLoteRelacional(bd);
    await bd.into(bd.ordenos).insert(OrdenosCompanion.insert(
      idOrdeno: 'o', idVaca: animal.idAnimal, idFinca: 'f',
      idUsuarioResponsable: 'u', fecha: fecha.subtract(const Duration(days: 1)),
      turno: 'mañana', litros: 1, fechaActualizacion: fecha));
    await expectLater(validarLoteRelacional(bd), throwsA(isA<Exception>()));
  });
}
