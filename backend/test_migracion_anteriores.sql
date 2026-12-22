-- Crear los datos de prueba ANTES de ejecutar migrar_animales_anteriores.sql.
INSERT INTO sync_fincas (id,nombre,municipio,updated_at_ms)
VALUES ('10000000-0000-4000-8000-000000000001','Finca','Tarija',1);
INSERT INTO "Animales" ("Id","IdFincaActual","CodigoInterno","Nombre","Sexo","Categoria","PrecisionFechaNacimiento","UpdatedAtMs","IsDeleted")
VALUES ('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','T1','Luna','hembra','vaca','desconocida',1000,false);
