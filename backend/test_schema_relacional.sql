-- Ejecutar únicamente en una base de pruebas después de schema_relacional.sql.
-- ROLLBACK asegura que los datos de esta prueba no se conservan.
BEGIN;
INSERT INTO sync_fincas (id,nombre,municipio,updated_at_ms)
VALUES ('10000000-0000-4000-8000-000000000001','Finca','Tarija',1);
INSERT INTO sync_usuarios (id,nombre,apellido,estado,rol_general,updated_at_ms)
VALUES ('20000000-0000-4000-8000-000000000001','Ana','Perez','activo','productor',1);
INSERT INTO sync_animales (id,id_finca_actual,id_parto_origen,codigo_interno,sexo,categoria,precision_fecha_nacimiento,updated_at_ms)
VALUES ('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001',NULL,'MADRE','hembra','vaca','desconocida',1),
       ('30000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001','CRIA','hembra','ternera','exacta',1);
INSERT INTO sync_eventos_reproductivos (id,id_hembra,id_finca,id_usuario_responsable,tipo_evento,fecha_evento_ms,precision_fecha,updated_at_ms)
VALUES ('40000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','parto',1,'exacta',1);
INSERT INTO sync_movimientos_inventario (id,id_animal,id_finca_destino,id_usuario_responsable,tipo_movimiento,fecha_movimiento_ms,updated_at_ms)
VALUES ('50000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','nacimiento',1,1);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
  IF (SELECT count(*) FROM sync_animales) <> 2 THEN
    RAISE EXCEPTION 'No se guardaron las dos fichas';
  END IF;
  BEGIN
    INSERT INTO sync_movimientos_inventario (id,id_animal,id_usuario_responsable,tipo_movimiento,fecha_movimiento_ms,updated_at_ms)
    VALUES ('50000000-0000-4000-8000-000000000002','30000000-0000-4000-8000-000000000099','20000000-0000-4000-8000-000000000001','muerte',2,2);
    RAISE EXCEPTION 'Se aceptó una referencia inexistente';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
END $$;
ROLLBACK;
