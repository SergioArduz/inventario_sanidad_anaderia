\set ON_ERROR_STOP on
CREATE ROLE prueba_api LOGIN NOSUPERUSER NOBYPASSRLS;
GRANT ganado_sync TO prueba_api;

INSERT INTO sync_fincas (id, nombre, municipio, updated_at_ms) VALUES
  ('10000000-0000-4000-8000-000000000001', 'Finca Uno', 'Tarija', 1),
  ('10000000-0000-4000-8000-000000000002', 'Finca Dos', 'Tarija', 1);

INSERT INTO sync_usuarios (id, nombre, apellido, estado, rol_general, updated_at_ms) VALUES
  ('20000000-0000-4000-8000-000000000001', 'Ana', 'Prueba', 'activo', 'productor', 1),
  ('20000000-0000-4000-8000-000000000002', 'Luis', 'Prueba', 'activo', 'productor', 1);

INSERT INTO sync_asignaciones_finca
  (id, id_finca, id_usuario, rol_en_finca, fecha_asignacion_ms, estado, updated_at_ms)
VALUES
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'editor', 1, 'activo', 1),
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', 'editor', 1, 'activo', 1);

-- Comprobar el rol de la API fuera de ASP.NET y al reutilizar una sesión.
SET ROLE prueba_api;
BEGIN;
SELECT set_config('ganado.usuario', '20000000-0000-4000-8000-000000000001', true),
       set_config('ganado.finca', '10000000-0000-4000-8000-000000000001', true);
DO $$ BEGIN
  IF (SELECT count(*) FROM sync_fincas) <> 1 OR (SELECT count(*) FROM sync_usuarios) <> 1 THEN
    RAISE EXCEPTION 'RLS no aisló el catálogo de la finca';
  END IF;
END $$;
COMMIT;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM sync_fincas) OR EXISTS (SELECT 1 FROM sync_usuarios) THEN
    RAISE EXCEPTION 'Quedó un ámbito de finca después de cerrar la transacción';
  END IF;
END $$;
RESET ROLE;
