-- Ejecutar en la base de datos de produccion.
-- Crea admin_irene con una contrasena temporal y exige cambiarla al iniciar sesion.
-- Si el usuario ya existe, el script falla y no cambia su contrasena.

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

BEGIN;
SET LOCAL search_path TO funeraria, public;

DO $$
DECLARE
    admin_role_id BIGINT;
    new_persona_id BIGINT;
BEGIN
    IF EXISTS (SELECT 1 FROM usuarios WHERE username = 'admin_irene') THEN
        RAISE EXCEPTION 'El usuario admin_irene ya existe; no se realizaron cambios.';
    END IF;

    SELECT id
    INTO admin_role_id
    FROM roles
    WHERE clave = 'ADMIN'
      AND activo = TRUE;

    IF admin_role_id IS NULL THEN
        RAISE EXCEPTION 'No existe un rol ADMIN activo en funeraria.roles.';
    END IF;

    INSERT INTO personas (nombre, ap_paterno, activo)
    VALUES ('Irene', 'Vargas', TRUE)
    RETURNING id INTO new_persona_id;

    INSERT INTO usuarios (
        persona_id,
        rol_id,
        username,
        password_hash,
        requiere_cambio_pw,
        activo
    )
    VALUES (
        new_persona_id,
        admin_role_id,
        'admin_irene',
        crypt('Admin123!', gen_salt('bf', 12)),
        TRUE,
        TRUE
    );
END;
$$;

COMMIT;

SELECT
    u.id,
    u.username,
    r.clave AS rol,
    u.activo,
    u.requiere_cambio_pw
FROM funeraria.usuarios u
JOIN funeraria.roles r ON r.id = u.rol_id
WHERE u.username = 'admin_irene';