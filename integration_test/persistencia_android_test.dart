import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_movimientos_drift.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android conserva animales y movimientos al cerrar la base', (
    tester,
  ) async {
    expect(Platform.isAndroid, isTrue, reason: 'Esta prueba requiere Android.');
    final temporal = await getTemporaryDirectory();
    final archivo = File('${temporal.path}/prueba_${const Uuid().v4()}.sqlite');
    BaseDeDatos? bd;
    try {
      BaseDeDatos abrir() => BaseDeDatos(
        driftDatabase(
          name: 'prueba_persistencia',
          native: DriftNativeOptions(databasePath: () async => archivo.path),
        ),
      );
      bd = abrir();
      final ahora = DateTime.now().toUtc();
      final finca = const Uuid().v4();
      final usuario = const Uuid().v4();
      await bd
          .into(bd.fincas)
          .insert(
            FincasCompanion.insert(
              idFinca: finca,
              nombre: 'Prueba Android',
              municipio: 'San Lorenzo',
              fechaActualizacion: ahora,
            ),
          );
      await bd
          .into(bd.usuarios)
          .insert(
            UsuariosCompanion.insert(
              idUsuario: usuario,
              nombre: 'Prueba',
              apellido: 'Android',
              estado: 'activo',
              rolGeneral: 'productor',
              fechaActualizacion: ahora,
            ),
          );
      final animal = await RepositorioAnimalesDrift(bd).registrarExistente(
        idFinca: finca,
        idUsuarioResponsable: usuario,
        codigoInterno: 'PRUEBA-ANDROID',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      await bd.close();
      bd = null;
      expect(await archivo.exists(), isTrue);

      bd = abrir();
      final recuperado = await RepositorioAnimalesDrift(bd)
          .obtener(animal.idAnimal);
      final movimientos = await RepositorioMovimientosDrift(bd)
          .listar(idAnimal: animal.idAnimal);
      expect(recuperado?.codigoInterno, 'PRUEBA-ANDROID');
      expect(recuperado?.idFincaActual, finca);
      expect(movimientos.single.tipoMovimiento, 'altaInicial');
      expect(movimientos.single.idUsuarioResponsable, usuario);
      expect(
        (await bd.customSelect('PRAGMA foreign_keys').getSingle())
            .data
            .values
            .single,
        1,
      );
      expect(await bd.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await bd?.close();
      for (final sufijo in ['', '-wal', '-shm']) {
        final temporal = File('${archivo.path}$sufijo');
        if (await temporal.exists()) {
          await temporal.delete();
        }
      }
    }
  });
}
