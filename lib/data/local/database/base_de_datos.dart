import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import 'tablas_ganaderas.dart';

part 'base_de_datos.g.dart';

@DriftDatabase(
  tables: [
    Fincas,
    Usuarios,
    AsignacionesFinca,
    Animales,
    MovimientosInventario,
    JornadasSanitarias,
    AtencionesAnimal,
    EventosReproductivos,
    Ordenos,
    EvidenciasFotograficas,
  ],
)
class BaseDeDatos extends _$BaseDeDatos {
  /// Permite inyectar un ejecutor aislado en las pruebas.
  BaseDeDatos(super.executor);

  /// Abre inventario_ganadero.sqlite en los documentos privados de la app.
  BaseDeDatos.local() : this(driftDatabase(name: 'inventario_ganadero'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(m.createAll),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
