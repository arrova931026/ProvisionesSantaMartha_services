ALTER TABLE funeraria.beneficiarios
  ADD COLUMN IF NOT EXISTS mascota_caracteristicas TEXT,
  ADD COLUMN IF NOT EXISTS mascota_foto_url VARCHAR(500),
  ADD COLUMN IF NOT EXISTS mascota_peso NUMERIC(10,3),
  ADD COLUMN IF NOT EXISTS mascota_raza VARCHAR(150),
  ADD COLUMN IF NOT EXISTS mascota_edad INTEGER;

ALTER TABLE funeraria.beneficiarios
  ALTER COLUMN mascota_edad TYPE INTEGER
  USING mascota_edad::INTEGER;

COMMENT ON COLUMN funeraria.beneficiarios.mascota_caracteristicas IS 'Características de la mascota beneficiaria.';
COMMENT ON COLUMN funeraria.beneficiarios.mascota_foto_url IS 'Ruta pública de la fotografía de la mascota beneficiaria.';
COMMENT ON COLUMN funeraria.beneficiarios.mascota_peso IS 'Peso de la mascota beneficiaria en kilogramos.';
COMMENT ON COLUMN funeraria.beneficiarios.mascota_raza IS 'Raza de la mascota beneficiaria.';
COMMENT ON COLUMN funeraria.beneficiarios.mascota_edad IS 'Edad de la mascota beneficiaria en años.';
