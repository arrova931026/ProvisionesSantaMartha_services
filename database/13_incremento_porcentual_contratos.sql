ALTER TABLE funeraria.contratos
  ADD COLUMN IF NOT EXISTS incremento_porcentual_aplicado SMALLINT NOT NULL DEFAULT 0;

WITH contratos_con_incremento AS (
    SELECT c.id,
           duracion.meses,
           CASE
               WHEN duracion.meses / 12 > 0 THEN 10 + ((duracion.meses / 12) - 1) * 5
               ELSE 0
           END AS porcentaje
    FROM funeraria.contratos c
    JOIN funeraria.planes_funerarios p ON p.id = c.plan_id
    CROSS JOIN LATERAL (
        SELECT GREATEST(0,
            EXTRACT(YEAR FROM age(c.fecha_vencimiento, c.fecha_inicio))::INTEGER * 12
            + EXTRACT(MONTH FROM age(c.fecha_vencimiento, c.fecha_inicio))::INTEGER
        ) AS meses
    ) duracion
    WHERE p.tipo_plan = 'HUMANOS'
      AND p.incremento_porcentual_anual = TRUE
      AND c.precio_contratado > 0
)
UPDATE funeraria.contratos c
SET incremento_porcentual_aplicado = cc.porcentaje,
    precio_contratado = ROUND(c.precio_contratado * (1 + cc.porcentaje / 100.0), 2)
FROM contratos_con_incremento cc
WHERE c.id = cc.id
  AND cc.porcentaje > 0
  AND c.mensualidad_pactada = ROUND(
      c.precio_contratado * (1 + cc.porcentaje / 100.0) / NULLIF(cc.meses, 0),
      2
  );