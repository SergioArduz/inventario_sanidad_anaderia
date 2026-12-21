-- Migración explícita desde la tabla central antigua "Animales".
-- Precondición: las fincas y los partos referenciados ya existen en el nuevo
-- esquema. Si falta una dependencia o hay UUID inválidos, no se migra nada.
BEGIN;
LOCK TABLE "Animales" IN SHARE MODE;
LOCK TABLE sync_animales IN SHARE ROW EXCLUSIVE MODE;

DO $$
DECLARE fila record;
BEGIN
  FOR fila IN SELECT "Id", "IdFincaActual", "IdPartoOrigen" FROM "Animales" LOOP
    BEGIN
      PERFORM fila."IdFincaActual"::uuid;
      IF fila."IdPartoOrigen" IS NOT NULL THEN
        PERFORM fila."IdPartoOrigen"::uuid;
      END IF;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'Animal % tiene un identificador de relación que no es UUID', fila."Id";
    END;
    IF NOT EXISTS (SELECT 1 FROM sync_fincas WHERE id = fila."IdFincaActual"::uuid) THEN
      RAISE EXCEPTION 'Falta la finca % del animal %; primero sincronice las dependencias', fila."IdFincaActual", fila."Id";
    END IF;
    IF fila."IdPartoOrigen" IS NOT NULL AND NOT EXISTS
       (SELECT 1 FROM sync_eventos_reproductivos WHERE id = fila."IdPartoOrigen"::uuid) THEN
      RAISE EXCEPTION 'Falta el parto % del animal %; primero sincronice las dependencias', fila."IdPartoOrigen", fila."Id";
    END IF;
  END LOOP;
END $$;

INSERT INTO sync_animales
  (id, id_finca_actual, id_parto_origen, codigo_interno, nombre, arete,
   sexo, categoria, fecha_nacimiento_ms, precision_fecha_nacimiento, updated_at_ms, is_deleted)
SELECT "Id", "IdFincaActual"::uuid, "IdPartoOrigen"::uuid, "CodigoInterno", "Nombre", "Arete",
       "Sexo", "Categoria", "FechaNacimientoMs", "PrecisionFechaNacimiento", "UpdatedAtMs", "IsDeleted"
FROM "Animales"
ON CONFLICT (id) DO UPDATE SET
  id_finca_actual = EXCLUDED.id_finca_actual, id_parto_origen = EXCLUDED.id_parto_origen,
  codigo_interno = EXCLUDED.codigo_interno, nombre = EXCLUDED.nombre, arete = EXCLUDED.arete,
  sexo = EXCLUDED.sexo, categoria = EXCLUDED.categoria,
  fecha_nacimiento_ms = EXCLUDED.fecha_nacimiento_ms,
  precision_fecha_nacimiento = EXCLUDED.precision_fecha_nacimiento,
  updated_at_ms = EXCLUDED.updated_at_ms, is_deleted = EXCLUDED.is_deleted
WHERE sync_animales.updated_at_ms < EXCLUDED.updated_at_ms;
COMMIT;
