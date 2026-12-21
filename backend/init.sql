-- Ejecutar una sola vez sobre la base PostgreSQL elegida.
CREATE TABLE IF NOT EXISTS "Animales" (
  "Id" uuid PRIMARY KEY,
  "IdFincaActual" text NOT NULL,
  "IdPartoOrigen" text NULL,
  "CodigoInterno" text NOT NULL,
  "Nombre" text NULL,
  "Arete" text NULL,
  "Sexo" text NOT NULL,
  "Categoria" text NOT NULL,
  "FechaNacimientoMs" bigint NULL,
  "PrecisionFechaNacimiento" text NOT NULL,
  "UpdatedAtMs" bigint NOT NULL,
  "IsDeleted" boolean NOT NULL
);
