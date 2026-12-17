ALTER TABLE funeraria.planes_funerarios
  ADD COLUMN IF NOT EXISTS incremento_porcentual_anual BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN funeraria.planes_funerarios.incremento_porcentual_anual IS
  'Incremento anual porcentual para planes de previsión de humanos: 10% al cumplir 12 meses y 5% adicional por cada 12 meses siguientes.';
