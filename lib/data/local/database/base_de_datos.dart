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
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await _crearMetadatosRelacionales();
      await _crearConflictosAnimales();
      await _crearHistorialRemotoConflicto();
      await _crearArchivoMovimientosConflicto();
      await _crearAmbitoSincronizacion();
      await _crearRecordatorios();
    }),
    onUpgrade: (m, desde, hasta) async {
      if (desde < 2) await _crearMetadatosRelacionales();
      if (desde < 3) await _crearMetadatosActividades();
      if (desde < 4) await _crearMetadatosEvidencias();
      if (desde < 5) await _crearConflictosAnimales();
      if (desde < 6) await _crearHistorialRemotoConflicto();
      if (desde < 7) await _crearArchivoMovimientosConflicto();
      if (desde < 8) await _crearAmbitoSincronizacion();
      if (desde < 9) await _crearRecordatorios();
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _crearRecordatorios() => customStatement('''
    CREATE TABLE recordatorios_locales (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      id_atencion TEXT NOT NULL UNIQUE,
      aviso_inmediato_fecha TEXT
    )
  ''');

  Future<void> _crearAmbitoSincronizacion() => customStatement('''
    CREATE TABLE ambito_sincronizacion (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      servidor TEXT NOT NULL,
      usuario TEXT NOT NULL,
      finca TEXT NOT NULL
    )
  ''');

  Future<void> _crearArchivoMovimientosConflicto() async {
    await customStatement('''CREATE TABLE archivo_movimientos_conflicto (
      id_historial INTEGER PRIMARY KEY REFERENCES historial_conflictos_animales(id),
      movimientos_locales TEXT NOT NULL,
      instantanea_remota TEXT
    )''');
  }

  Future<void> _crearHistorialRemotoConflicto() async {
    await customStatement('''CREATE TABLE historial_remoto_conflicto (
      id_animal TEXT PRIMARY KEY REFERENCES conflictos_animales(id_animal) ON DELETE CASCADE,
      movimientos TEXT NOT NULL,
      fincas TEXT NOT NULL,
      usuarios TEXT NOT NULL
    )''');
  }

  Future<void> _crearConflictosAnimales() async {
    await customStatement('''CREATE TABLE conflictos_animales (
      id_animal TEXT PRIMARY KEY REFERENCES animales(id_animal),
      version_remota INTEGER NOT NULL,
      copia_remota TEXT NOT NULL,
      creada_en INTEGER NOT NULL
    )''');
    await customStatement('''CREATE TABLE historial_conflictos_animales (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      id_animal TEXT NOT NULL,
      copia_local TEXT NOT NULL,
      copia_remota TEXT NOT NULL,
      eleccion TEXT NOT NULL,
      resuelta_en INTEGER NOT NULL
    )''');
  }

  /// Se conserva el esquema original y su precisión de microsegundos. Esta
  /// tabla auxiliar representa el estado y el instante de intercambio en ms.
  Future<void> _crearMetadatosRelacionales() async {
    await customStatement('''CREATE TABLE sync_metadata (
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      remote_id TEXT,
      sync_status TEXT NOT NULL CHECK(sync_status IN
        ('PENDING_INSERT', 'PENDING_UPDATE', 'PENDING_DELETE', 'SYNCED')),
      updated_at_ms INTEGER NOT NULL,
      is_deleted INTEGER NOT NULL CHECK(is_deleted IN (0, 1)),
      PRIMARY KEY (entity_type, entity_id)
    )''');
    const tablas = {
      'fincas': 'id_finca',
      'usuarios': 'id_usuario',
      'asignaciones_finca': 'id_asignacion',
      'animales': 'id_animal',
      'movimientos_inventario': 'id_movimiento',
      'eventos_reproductivos': 'id_evento',
    };
    for (final entrada in tablas.entries) {
      final tabla = entrada.key;
      final id = entrada.value;
      // Los valores pendientes de la versión 1 no distinguían inserción y
      // edición. PENDING_INSERT es seguro porque el servidor usa UUID idempotente.
      await customStatement('''INSERT INTO sync_metadata
        SELECT '$tabla', $id,
          CASE WHEN estado_sync = 'sincronizado' THEN $id ELSE NULL END,
          CASE WHEN estado_sync = 'sincronizado' THEN 'SYNCED'
               WHEN fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE'
               ELSE 'PENDING_INSERT' END,
          CAST(fecha_actualizacion / 1000 AS INTEGER),
          CASE WHEN fecha_eliminacion IS NULL THEN 0 ELSE 1 END FROM $tabla''');
      for (final operacion in ['INSERT', 'UPDATE']) {
        await customStatement(
          '''CREATE TRIGGER sync_${tabla}_${operacion.toLowerCase()}
          AFTER $operacion ON $tabla BEGIN
          INSERT INTO sync_metadata(entity_type, entity_id, remote_id, sync_status, updated_at_ms, is_deleted)
          VALUES ('$tabla', NEW.$id,
            CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.$id ELSE NULL END,
            CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED'
                 WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE'
                 ELSE 'PENDING_INSERT' END,
            CAST(NEW.fecha_actualizacion / 1000 AS INTEGER),
            CASE WHEN NEW.fecha_eliminacion IS NULL THEN 0 ELSE 1 END)
          ON CONFLICT(entity_type, entity_id) DO UPDATE SET
            remote_id = CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.$id ELSE sync_metadata.remote_id END,
            sync_status = CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED'
              WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE'
              WHEN sync_metadata.remote_id IS NULL THEN 'PENDING_INSERT'
              ELSE 'PENDING_UPDATE' END,
            updated_at_ms = excluded.updated_at_ms,
            is_deleted = excluded.is_deleted;
          END''',
        );
      }
    }
    await _crearMetadatosActividades();
    await _crearMetadatosEvidencias();
  }

  Future<void> _crearMetadatosEvidencias() async {
    await customStatement(
      '''INSERT OR IGNORE INTO sync_metadata
      SELECT 'evidencias_fotograficas', id_evidencia, CASE WHEN estado_sync = 'sincronizado' THEN id_evidencia ELSE NULL END,
      CASE WHEN estado_sync = 'sincronizado' THEN 'SYNCED' WHEN fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' ELSE 'PENDING_INSERT' END,
      CAST(fecha_actualizacion / 1000 AS INTEGER), CASE WHEN fecha_eliminacion IS NULL THEN 0 ELSE 1 END FROM evidencias_fotograficas''',
    );
    for (final operacion in ['INSERT', 'UPDATE']) {
      await customStatement(
        '''CREATE TRIGGER IF NOT EXISTS sync_evidencias_fotograficas_${operacion.toLowerCase()}
      AFTER $operacion ON evidencias_fotograficas BEGIN
      INSERT INTO sync_metadata(entity_type,entity_id,remote_id,sync_status,updated_at_ms,is_deleted)
      VALUES ('evidencias_fotograficas', NEW.id_evidencia, CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.id_evidencia ELSE NULL END,
      CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED' WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' ELSE 'PENDING_INSERT' END,
      CAST(NEW.fecha_actualizacion / 1000 AS INTEGER), CASE WHEN NEW.fecha_eliminacion IS NULL THEN 0 ELSE 1 END)
      ON CONFLICT(entity_type,entity_id) DO UPDATE SET
      remote_id = CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.id_evidencia ELSE sync_metadata.remote_id END,
      sync_status = CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED' WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' WHEN sync_metadata.remote_id IS NULL THEN 'PENDING_INSERT' ELSE 'PENDING_UPDATE' END,
      updated_at_ms = excluded.updated_at_ms, is_deleted = excluded.is_deleted;
      END''',
      );
    }
  }

  Future<void> _crearMetadatosActividades() async {
    const tablas = {
      'jornadas_sanitarias': 'id_jornada',
      'atenciones_animal': 'id_atencion',
      'ordenos': 'id_ordeno',
    };
    for (final entrada in tablas.entries) {
      final tabla = entrada.key;
      final id = entrada.value;
      await customStatement(
        '''INSERT OR IGNORE INTO sync_metadata
        SELECT '$tabla', $id, CASE WHEN estado_sync = 'sincronizado' THEN $id ELSE NULL END,
          CASE WHEN estado_sync = 'sincronizado' THEN 'SYNCED' WHEN fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' ELSE 'PENDING_INSERT' END,
          CAST(fecha_actualizacion / 1000 AS INTEGER), CASE WHEN fecha_eliminacion IS NULL THEN 0 ELSE 1 END FROM $tabla''',
      );
      for (final operacion in ['INSERT', 'UPDATE']) {
        await customStatement(
          '''CREATE TRIGGER IF NOT EXISTS sync_${tabla}_${operacion.toLowerCase()}
          AFTER $operacion ON $tabla BEGIN
          INSERT INTO sync_metadata(entity_type,entity_id,remote_id,sync_status,updated_at_ms,is_deleted)
          VALUES ('$tabla', NEW.$id, CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.$id ELSE NULL END,
            CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED' WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' ELSE 'PENDING_INSERT' END,
            CAST(NEW.fecha_actualizacion / 1000 AS INTEGER), CASE WHEN NEW.fecha_eliminacion IS NULL THEN 0 ELSE 1 END)
          ON CONFLICT(entity_type,entity_id) DO UPDATE SET
            remote_id = CASE WHEN NEW.estado_sync = 'sincronizado' THEN NEW.$id ELSE sync_metadata.remote_id END,
            sync_status = CASE WHEN NEW.estado_sync = 'sincronizado' THEN 'SYNCED' WHEN NEW.fecha_eliminacion IS NOT NULL THEN 'PENDING_DELETE' WHEN sync_metadata.remote_id IS NULL THEN 'PENDING_INSERT' ELSE 'PENDING_UPDATE' END,
            updated_at_ms = excluded.updated_at_ms, is_deleted = excluded.is_deleted;
          END''',
        );
      }
    }
  }
}
