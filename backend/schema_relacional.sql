-- Esquema nuevo para la sincronización relacional. No modifica ni migra la
-- tabla "Animales" de la versión anterior. Ejecutar en una base de pruebas.
BEGIN;

CREATE TABLE IF NOT EXISTS sync_fincas (
  id uuid PRIMARY KEY,
  nombre text NOT NULL,
  municipio text NOT NULL,
  comunidad text,
  descripcion text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS sync_usuarios (
  id uuid PRIMARY KEY,
  nombre text NOT NULL,
  apellido text NOT NULL,
  telefono text,
  estado text NOT NULL,
  rol_general text NOT NULL,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS sync_asignaciones_finca (
  id uuid PRIMARY KEY,
  id_finca uuid NOT NULL REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_usuario uuid NOT NULL REFERENCES sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED,
  rol_en_finca text NOT NULL,
  fecha_asignacion_ms bigint NOT NULL,
  estado text NOT NULL,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS sync_animales (
  id uuid PRIMARY KEY,
  version bigint NOT NULL DEFAULT 1,
  id_finca_actual uuid NOT NULL REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_parto_origen uuid,
  codigo_interno text NOT NULL UNIQUE,
  nombre text,
  arete text,
  sexo text NOT NULL,
  categoria text NOT NULL,
  fecha_nacimiento_ms bigint,
  precision_fecha_nacimiento text NOT NULL,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS sync_eventos_reproductivos (
  id uuid PRIMARY KEY,
  id_hembra uuid NOT NULL REFERENCES sync_animales(id) DEFERRABLE INITIALLY DEFERRED,
  id_finca uuid NOT NULL REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_usuario_responsable uuid NOT NULL REFERENCES sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED,
  tipo_evento text NOT NULL,
  fecha_evento_ms bigint NOT NULL,
  precision_fecha text NOT NULL,
  fecha_probable_parto_ms bigint,
  observaciones text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

-- La relación animal-parto es circular; la verificación se difiere hasta COMMIT.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'sync_animal_parto_fk'
                 AND conrelid = 'sync_animales'::regclass) THEN
    ALTER TABLE sync_animales ADD CONSTRAINT sync_animal_parto_fk
      FOREIGN KEY (id_parto_origen) REFERENCES sync_eventos_reproductivos(id)
      DEFERRABLE INITIALLY DEFERRED;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS sync_movimientos_inventario (
  id uuid PRIMARY KEY,
  id_animal uuid NOT NULL REFERENCES sync_animales(id) DEFERRABLE INITIALLY DEFERRED,
  id_finca_origen uuid REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_finca_destino uuid REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_usuario_responsable uuid NOT NULL REFERENCES sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED,
  tipo_movimiento text NOT NULL,
  fecha_movimiento_ms bigint NOT NULL,
  observaciones text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS sync_movimientos_animal_idx
  ON sync_movimientos_inventario(id_animal, fecha_movimiento_ms);

CREATE TABLE IF NOT EXISTS sync_jornadas_sanitarias (
  id uuid PRIMARY KEY, id_finca uuid NOT NULL REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_usuario_responsable uuid NOT NULL REFERENCES sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED,
  tipo_atencion text NOT NULL, fecha_jornada_ms bigint NOT NULL, motivo text, observaciones text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0), is_deleted boolean NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS sync_atenciones_animal (
  id uuid PRIMARY KEY, id_jornada uuid NOT NULL REFERENCES sync_jornadas_sanitarias(id) DEFERRABLE INITIALLY DEFERRED,
  id_animal uuid NOT NULL REFERENCES sync_animales(id) DEFERRABLE INITIALLY DEFERRED,
  estado_atencion text NOT NULL, fecha_realizacion_ms bigint, producto text, responsable_aplicacion text,
  fecha_proxima_indicada_ms bigint, observaciones text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0), is_deleted boolean NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS sync_ordenos (
  id uuid PRIMARY KEY, id_vaca uuid NOT NULL REFERENCES sync_animales(id) DEFERRABLE INITIALLY DEFERRED,
  id_finca uuid NOT NULL REFERENCES sync_fincas(id) DEFERRABLE INITIALLY DEFERRED,
  id_usuario_responsable uuid NOT NULL REFERENCES sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED,
  fecha_ms bigint NOT NULL, turno text NOT NULL, litros double precision NOT NULL CHECK (litros > 0), observaciones text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0), is_deleted boolean NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS sync_evidencias_fotograficas (
  id uuid PRIMARY KEY, id_animal uuid REFERENCES sync_animales(id) DEFERRABLE INITIALLY DEFERRED,
  id_atencion uuid REFERENCES sync_atenciones_animal(id) DEFERRABLE INITIALLY DEFERRED,
  fecha_captura_ms bigint NOT NULL, descripcion text, contenido_base64 text,
  updated_at_ms bigint NOT NULL CHECK (updated_at_ms > 0), is_deleted boolean NOT NULL DEFAULT false,
  CHECK ((id_animal IS NULL) <> (id_atencion IS NULL)),
  CHECK (is_deleted OR contenido_base64 IS NOT NULL)
);
COMMIT;
