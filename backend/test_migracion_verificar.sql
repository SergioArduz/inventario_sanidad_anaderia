DO $$ BEGIN
  IF (SELECT count(*) FROM sync_animales WHERE id = '30000000-0000-4000-8000-000000000001' AND nombre = 'Luna') <> 1 THEN
    RAISE EXCEPTION 'La migración o su reintento alteró la ficha';
  END IF;
END $$;
