import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/domain/repositorios/repositorio_animales.dart';

void main() {
  test(
    'Drift observa fichas y movimientos, respeta búsqueda y conserva bajas',
    () async {
      final bd = BaseDeDatos(NativeDatabase.memory());
      addTearDown(bd.close);
      final ahora = DateTime.utc(2026);
      final repo = RepositorioAnimalesDrift(bd, ahora: () => ahora);
      await bd
          .into(bd.fincas)
          .insert(
            FincasCompanion.insert(
              idFinca: 'f1',
              nombre: 'Finca',
              municipio: 'Tarija',
              fechaActualizacion: ahora,
            ),
          );
      await bd
          .into(bd.usuarios)
          .insert(
            UsuariosCompanion.insert(
              idUsuario: 'u1',
              nombre: 'Ana',
              apellido: 'Pérez',
              estado: 'activo',
              rolGeneral: 'ganadero',
              fechaActualizacion: ahora,
            ),
          );
      final flujo = StreamIterator(
        repo.observar(busqueda: 'LU', soloActivos: true),
      );
      addTearDown(flujo.cancel);
      expect(await flujo.moveNext(), isTrue);
      expect(flujo.current, isEmpty);
      final siguienteAlta = flujo.moveNext();
      final animal = await repo.registrarIngreso(
        tipo: TipoIngresoAnimal.compra,
        fechaIngreso: DateTime.utc(2024),
        idFinca: 'f1',
        idUsuarioResponsable: 'u1',
        codigoInterno: '001',
        nombre: 'Luna',
        sexo: 'hembra',
        categoria: 'vaca',
        precisionFechaNacimiento: 'desconocida',
      );
      expect(await siguienteAlta.timeout(const Duration(seconds: 5)), isTrue);
      expect(flujo.current.single.idAnimal, animal.idAnimal);
      final siguienteBaja = flujo.moveNext();
      await repo.registrarBaja(
        idAnimal: animal.idAnimal,
        idUsuarioResponsable: 'u1',
        tipoMovimiento: 'venta',
        fechaMovimiento: DateTime.utc(2025),
      );
      expect(await siguienteBaja.timeout(const Duration(seconds: 5)), isTrue);
      expect(flujo.current, isEmpty);
      expect(await repo.obtener(animal.idAnimal), isNotNull);
      expect(await repo.listar(busqueda: 'LU'), hasLength(1));
    },
  );
}
