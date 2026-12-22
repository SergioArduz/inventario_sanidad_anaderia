-- Ejecutar antes de desplegar el protocolo de versiones de animales.
BEGIN;
ALTER TABLE sync_animales ADD COLUMN IF NOT EXISTS version bigint NOT NULL DEFAULT 1;
COMMIT;
