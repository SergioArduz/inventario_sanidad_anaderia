-- Ejecutar como propietario del esquema, nunca con el usuario de la API.
BEGIN;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'ganado_sync') THEN
    CREATE ROLE ganado_sync NOLOGIN NOSUPERUSER NOBYPASSRLS;
  END IF;
END $$;

CREATE FUNCTION public.ganado_finca_actual() RETURNS uuid
LANGUAGE sql STABLE SET search_path = pg_catalog
AS $$ SELECT NULLIF(current_setting('ganado.finca', true), '')::uuid $$;

CREATE FUNCTION public.ganado_permite(finca uuid, escribir boolean) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog
AS $$
  SELECT finca = public.ganado_finca_actual() AND EXISTS (
    SELECT 1 FROM public.sync_asignaciones_finca a
      JOIN public.sync_usuarios u ON u.id = a.id_usuario
      JOIN public.sync_fincas f ON f.id = a.id_finca
    WHERE a.id_finca = finca AND a.id_usuario = NULLIF(current_setting('ganado.usuario', true), '')::uuid
      AND a.estado = 'activo' AND u.estado = 'activo'
      AND NOT (a.is_deleted OR u.is_deleted OR f.is_deleted)
      AND (a.rol_en_finca IN ('administrador', 'editor', 'productor')
           OR (NOT escribir AND a.rol_en_finca = 'lector'))
  )
$$;

CREATE FUNCTION public.ganado_usuario_registrado(usuario uuid, finca uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog
AS $$
  SELECT public.ganado_permite(finca, false) AND EXISTS (
    SELECT 1 FROM public.sync_asignaciones_finca a
    WHERE a.id_finca = finca AND a.id_usuario = usuario
  )
$$;

REVOKE ALL ON FUNCTION public.ganado_finca_actual(), public.ganado_permite(uuid, boolean),
  public.ganado_usuario_registrado(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.ganado_finca_actual(), public.ganado_permite(uuid, boolean),
  public.ganado_usuario_registrado(uuid, uuid) TO ganado_sync;
GRANT USAGE ON SCHEMA public TO ganado_sync;

ALTER TABLE sync_animales ADD CONSTRAINT sync_animal_id_finca UNIQUE (id, id_finca_actual);
ALTER TABLE sync_eventos_reproductivos ADD CONSTRAINT sync_evento_id_finca UNIQUE (id, id_finca);
ALTER TABLE sync_jornadas_sanitarias ADD CONSTRAINT sync_jornada_id_finca UNIQUE (id, id_finca);

ALTER TABLE sync_movimientos_inventario ADD COLUMN finca_ambito uuid;
UPDATE sync_movimientos_inventario m SET finca_ambito = a.id_finca_actual
FROM sync_animales a WHERE a.id = m.id_animal;
DO $$ BEGIN
  IF EXISTS (
    SELECT 1 FROM sync_movimientos_inventario
    WHERE (id_finca_origen IS NOT NULL AND id_finca_origen <> finca_ambito)
       OR (id_finca_destino IS NOT NULL AND id_finca_destino <> finca_ambito)
  ) THEN
    RAISE EXCEPTION 'Existen traslados entre fincas. Clasifique el historial con el propietario de los datos antes de activar el aislamiento.';
  END IF;
END $$;
ALTER TABLE sync_movimientos_inventario
  ALTER COLUMN finca_ambito SET NOT NULL,
  ALTER COLUMN finca_ambito SET DEFAULT public.ganado_finca_actual(),
  ADD CONSTRAINT sync_movimiento_una_finca CHECK (
    (id_finca_origen IS NULL OR id_finca_origen = finca_ambito)
    AND (id_finca_destino IS NULL OR id_finca_destino = finca_ambito)
  ),
  ADD CONSTRAINT sync_movimiento_animal_finca FOREIGN KEY (id_animal, finca_ambito)
    REFERENCES sync_animales (id, id_finca_actual) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sync_atenciones_animal ADD COLUMN finca_ambito uuid;
UPDATE sync_atenciones_animal t SET finca_ambito = j.id_finca
FROM sync_jornadas_sanitarias j WHERE j.id = t.id_jornada;
ALTER TABLE sync_atenciones_animal
  ALTER COLUMN finca_ambito SET NOT NULL,
  ALTER COLUMN finca_ambito SET DEFAULT public.ganado_finca_actual(),
  ADD CONSTRAINT sync_atencion_id_finca UNIQUE (id, finca_ambito),
  ADD CONSTRAINT sync_atencion_jornada_finca FOREIGN KEY (id_jornada, finca_ambito)
    REFERENCES sync_jornadas_sanitarias (id, id_finca) DEFERRABLE INITIALLY DEFERRED,
  ADD CONSTRAINT sync_atencion_animal_finca FOREIGN KEY (id_animal, finca_ambito)
    REFERENCES sync_animales (id, id_finca_actual) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sync_evidencias_fotograficas ADD COLUMN finca_ambito uuid;
UPDATE sync_evidencias_fotograficas e SET finca_ambito =
  COALESCE((SELECT id_finca_actual FROM sync_animales WHERE id = e.id_animal),
           (SELECT finca_ambito FROM sync_atenciones_animal WHERE id = e.id_atencion));
ALTER TABLE sync_evidencias_fotograficas
  ALTER COLUMN finca_ambito SET NOT NULL,
  ALTER COLUMN finca_ambito SET DEFAULT public.ganado_finca_actual(),
  ADD CONSTRAINT sync_foto_animal_finca FOREIGN KEY (id_animal, finca_ambito)
    REFERENCES sync_animales (id, id_finca_actual) DEFERRABLE INITIALLY DEFERRED,
  ADD CONSTRAINT sync_foto_atencion_finca FOREIGN KEY (id_atencion, finca_ambito)
    REFERENCES sync_atenciones_animal (id, finca_ambito) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sync_animales ADD CONSTRAINT sync_animal_parto_finca
  FOREIGN KEY (id_parto_origen, id_finca_actual) REFERENCES sync_eventos_reproductivos (id, id_finca)
  DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE sync_eventos_reproductivos ADD CONSTRAINT sync_evento_animal_finca
  FOREIGN KEY (id_hembra, id_finca) REFERENCES sync_animales (id, id_finca_actual)
  DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE sync_ordenos ADD CONSTRAINT sync_ordeno_animal_finca
  FOREIGN KEY (id_vaca, id_finca) REFERENCES sync_animales (id, id_finca_actual)
  DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sync_animales DROP CONSTRAINT sync_animales_codigo_interno_key;
ALTER TABLE sync_animales ADD CONSTRAINT sync_codigo_por_finca UNIQUE (id_finca_actual, codigo_interno);

ALTER TABLE sync_fincas ENABLE ROW LEVEL SECURITY;
ALTER TABLE sync_usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE sync_asignaciones_finca ENABLE ROW LEVEL SECURITY;
CREATE POLICY ganado_lectura ON sync_fincas FOR SELECT TO ganado_sync USING (public.ganado_permite(id, false));
CREATE POLICY ganado_lectura ON sync_usuarios FOR SELECT TO ganado_sync
  USING (public.ganado_usuario_registrado(id, public.ganado_finca_actual()));
CREATE POLICY ganado_lectura ON sync_asignaciones_finca FOR SELECT TO ganado_sync USING (public.ganado_permite(id_finca, false));
GRANT SELECT ON sync_fincas, sync_usuarios, sync_asignaciones_finca TO ganado_sync;

DO $$
DECLARE entry record;
DECLARE responsable text;
DECLARE asignaciones_completas boolean;
BEGIN
  FOR entry IN SELECT * FROM (VALUES
    ('animales', 'id_finca_actual', false), ('movimientos_inventario', 'finca_ambito', true),
    ('eventos_reproductivos', 'id_finca', true), ('jornadas_sanitarias', 'id_finca', true),
    ('atenciones_animal', 'finca_ambito', false), ('ordenos', 'id_finca', true),
    ('evidencias_fotograficas', 'finca_ambito', false)
  ) AS t(tabla, columna, tiene_responsable)
  LOOP
    responsable := CASE WHEN entry.tiene_responsable THEN
      format(' AND public.ganado_usuario_registrado(id_usuario_responsable, %I)', entry.columna)
      ELSE '' END;
    IF entry.tiene_responsable THEN
      -- El propietario revisa los responsables históricos antes de seguir.
      EXECUTE format('SELECT NOT EXISTS (SELECT 1 FROM public.sync_%I r WHERE NOT EXISTS (
        SELECT 1 FROM public.sync_asignaciones_finca m WHERE m.id_finca = r.%I AND m.id_usuario = r.id_usuario_responsable))',
        entry.tabla, entry.columna) INTO STRICT asignaciones_completas;
      IF NOT asignaciones_completas THEN
        RAISE EXCEPTION 'Faltan asignaciones históricas de responsables en %', entry.tabla;
      END IF;
    END IF;
    EXECUTE format('ALTER TABLE public.sync_%I ENABLE ROW LEVEL SECURITY', entry.tabla);
    EXECUTE format('CREATE POLICY ganado_lectura ON public.sync_%I FOR SELECT TO ganado_sync USING (public.ganado_permite(%I, false))',
      entry.tabla, entry.columna);
    EXECUTE format('CREATE POLICY ganado_insertar ON public.sync_%I FOR INSERT TO ganado_sync WITH CHECK (public.ganado_permite(%I, true)%s)',
      entry.tabla, entry.columna, responsable);
    EXECUTE format('CREATE POLICY ganado_actualizar ON public.sync_%I FOR UPDATE TO ganado_sync USING (public.ganado_permite(%I, true)) WITH CHECK (public.ganado_permite(%I, true)%s)',
      entry.tabla, entry.columna, entry.columna, responsable);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON public.sync_%I TO ganado_sync', entry.tabla);
    EXECUTE format('CREATE INDEX ON public.sync_%I (%I)', entry.tabla, entry.columna);
  END LOOP;
END $$;

COMMIT;
