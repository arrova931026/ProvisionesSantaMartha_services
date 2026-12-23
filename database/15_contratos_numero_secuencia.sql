DO $$
DECLARE
    max_numero BIGINT;
BEGIN
    IF to_regclass('funeraria.contratos_numero_seq') IS NULL THEN
        SELECT COALESCE(MAX(substring(numero_contrato FROM '([0-9]+)$')::BIGINT), 0)
        INTO max_numero
        FROM funeraria.contratos
        WHERE numero_contrato ~ '^SHSM-[0-9]{4}-[0-9]+$';

        EXECUTE format(
            'CREATE SEQUENCE funeraria.contratos_numero_seq START WITH %s',
            max_numero + 1
        );
    END IF;
END
$$;