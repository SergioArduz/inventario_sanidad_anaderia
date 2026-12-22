import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';

import 'base_de_datos.dart';

/// Inserción explícita e idempotente para bases de desarrollo.
Future<void> cargarDatosDesarrollo(BaseDeDatos bd) async {
  if (!kDebugMode) {
    throw StateError(
      'Los datos de ejemplo solo están disponibles en modo debug.',
    );
  }
  await bd.transaction(() async {
    const finca = 'b6288e1c-28ec-452b-bfed-b9e294c4d001';
    const usuario = 'b6288e1c-28ec-452b-bfed-b9e294c4d002';
    const animal = 'b6288e1c-28ec-452b-bfed-b9e294c4d003';
    const movimiento = 'b6288e1c-28ec-452b-bfed-b9e294c4d004';
    final ahora = DateTime.now().toUtc();
    // No reactivar ni sobrescribir registros que ya existan.
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: finca,
            nombre: 'Finca de ejemplo',
            municipio: 'San Lorenzo',
            fechaActualizacion: ahora,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: usuario,
            nombre: 'Usuario',
            apellido: 'Ejemplo',
            estado: 'activo',
            rolGeneral: 'productor',
            fechaActualizacion: ahora,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    // Si el código pertenece a otro animal, evitar crear un movimiento huérfano.
    final existente = await (bd.select(
      bd.animales,
    )..where((a) => a.codigoInterno.equals('EJEMPLO-001'))).getSingleOrNull();
    if (existente != null && existente.idAnimal != animal) {
      throw StateError('El código de ejemplo ya pertenece a otro animal.');
    }
    await bd
        .into(bd.animales)
        .insert(
          AnimalesCompanion.insert(
            idAnimal: animal,
            idFincaActual: finca,
            codigoInterno: 'EJEMPLO-001',
            nombre: const Value('Estrella'),
            sexo: 'hembra',
            categoria: 'vaca',
            precisionFechaNacimiento: 'desconocida',
            fechaActualizacion: ahora,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await bd
        .into(bd.movimientosInventario)
        .insert(
          MovimientosInventarioCompanion.insert(
            idMovimiento: movimiento,
            idAnimal: animal,
            idFincaDestino: const Value(finca),
            idUsuarioResponsable: usuario,
            tipoMovimiento: 'altaInicial',
            fechaMovimiento: ahora,
            fechaActualizacion: ahora,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  });
}
