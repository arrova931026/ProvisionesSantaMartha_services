-- MariaDB: crea un usuario administrador con una persona tecnica asociada.
-- p_password_hash debe ser un hash BCrypt generado por Spring con strength 12;
-- nunca pasar la contrasena en texto plano a este procedimiento.

DROP PROCEDURE IF EXISTS sp_crear_usuario_admin;

DELIMITER //
CREATE PROCEDURE sp_crear_usuario_admin(
    IN p_username VARCHAR(100),
    IN p_password_hash VARCHAR(60)
)
SQL SECURITY DEFINER
MODIFIES SQL DATA
BEGIN
    DECLARE v_role_id BIGINT DEFAULT NULL;
    DECLARE v_persona_id BIGINT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_username = TRIM(p_username);

    IF p_username IS NULL OR p_username = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre de usuario es obligatorio';
    END IF;

    IF p_password_hash IS NULL
       OR CHAR_LENGTH(p_password_hash) <> 60
       OR LEFT(p_password_hash, 7) <> '$2a$12$' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Se requiere un hash BCrypt strength 12, no texto plano';
    END IF;

    START TRANSACTION;

    IF EXISTS (
        SELECT 1
        FROM usuarios
        WHERE username = p_username
          AND deleted_at IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ya existe un usuario activo con ese nombre';
    END IF;

    SELECT id INTO v_role_id
    FROM roles
    WHERE clave = 'ADMIN'
      AND activo = TRUE
    LIMIT 1;

    IF v_role_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe un rol ADMIN activo';
    END IF;

    INSERT INTO personas (nombre, ap_paterno, ap_materno, activo)
    VALUES ('Administrador', 'Sistema', NULL, TRUE);

    SET v_persona_id = LAST_INSERT_ID();

    INSERT INTO usuarios (
        persona_id,
        rol_id,
        username,
        password_hash,
        requiere_cambio_pw,
        activo
    ) VALUES (
        v_persona_id,
        v_role_id,
        p_username,
        p_password_hash,
        TRUE,
        TRUE
    );

    COMMIT;

    SELECT
        u.id,
        u.username,
        r.clave AS rol,
        u.requiere_cambio_pw
    FROM usuarios u
    JOIN roles r ON r.id = u.rol_id
    WHERE u.id = LAST_INSERT_ID();
END//
DELIMITER ;