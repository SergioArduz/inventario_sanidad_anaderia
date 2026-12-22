import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/registro_sanitario.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_atenciones_drift.dart';

void main() {
  test('registra atención y pendiente, y revierte jornada si falla la atención', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    final fecha = DateTime.now().subtract(const Duration(days: 1));
    await bd.into(bd.fincas).insert(FincasCompanion.insert(idFinca: 'f', nombre: 'Finca', municipio: 'Tarija', fechaActualizacion: fecha));
    await bd.into(bd.usuarios).insert(UsuariosCompanion.insert(idUsuario: 'u', nombre: 'Ana', apellido: 'Pérez', estado: 'activo', rolGeneral: 'productor', fechaActualizacion: fecha));
    final animal = await RepositorioAnimalesDrift(bd, ahora: () => fecha).registrarExistente(idFinca: 'f', idUsuarioResponsable: 'u', codigoInterno: 'A1', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida');
    final registro = RegistroSanitario(bd);
    await registro.registrar(idAnimal: animal.idAnimal, idFinca: 'f', idResponsable: 'u', tipo: 'vacuna', fecha: fecha, proxima: fecha.add(const Duration(days: 30)));
    final repo = RepositorioAtencionesDrift(bd);
    expect(await repo.listarRealizadas(idAnimal: animal.idAnimal), hasLength(1));
    expect(await repo.listarPendientes(idAnimal: animal.idAnimal), hasLength(1));
    await expectLater(registro.registrar(idAnimal: 'inexistente', idFinca: 'f', idResponsable: 'u', tipo: 'vacuna', fecha: fecha), throwsException);
    expect(await bd.select(bd.jornadasSanitarias).get(), hasLength(1));
  });
}
