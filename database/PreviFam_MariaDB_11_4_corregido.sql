-- PostgreSQL 18.7 -> MariaDB 11.4.13; importar en una base vacia seleccionada.

SET NAMES utf8mb4 COLLATE utf8mb4_bin;

SET @old_time_zone = @@session.time_zone;

SET time_zone = '+00:00';

SET @old_sql_mode = @@session.sql_mode;

SET sql_mode = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION';

CREATE TABLE auditoria (
    id bigint NOT NULL AUTO_INCREMENT,
    usuario_id bigint,
    tabla varchar(100) NOT NULL,
    registro_id bigint NOT NULL,
    accion varchar(20) NOT NULL,
    datos_anteriores JSON,
    datos_nuevos JSON,
    ip_origen varchar(43),
    user_agent text,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT auditoria_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE beneficiarios (
    id bigint NOT NULL AUTO_INCREMENT,
    contrato_id bigint NOT NULL,
    persona_id bigint NOT NULL,
    parentesco_id bigint,
    porcentaje_cobertura numeric(5,2) DEFAULT 100.00 NOT NULL,
    es_titular boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    mascota_caracteristicas text COMMENT 'Características de la mascota beneficiaria.',
    mascota_foto_url varchar(500) COMMENT 'Ruta pública de la fotografía de la mascota beneficiaria.',
    mascota_peso numeric(10,3) COMMENT 'Peso de la mascota beneficiaria en kilogramos.',
    mascota_raza varchar(150) COMMENT 'Raza de la mascota beneficiaria.',
    mascota_edad integer COMMENT 'Edad de la mascota beneficiaria en años.',
    CONSTRAINT beneficiarios_porcentaje_cobertura_check CHECK (((porcentaje_cobertura > (0)) AND (porcentaje_cobertura <= (100)))),
    CONSTRAINT beneficiarios_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE catalogo_articulos (
    id bigint NOT NULL AUTO_INCREMENT,
    categoria_id bigint NOT NULL,
    nombre varchar(200) NOT NULL,
    descripcion text,
    precio_unitario numeric(10,2),
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT catalogo_articulos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE categorias_articulo (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT categorias_articulo_clave_key UNIQUE (clave),
    CONSTRAINT categorias_articulo_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE cobros_programados (
    id bigint NOT NULL AUTO_INCREMENT,
    contrato_id bigint NOT NULL,
    numero_mensualidad smallint NOT NULL,
    fecha_programada date NOT NULL,
    monto numeric(10,2) NOT NULL,
    estado_id bigint NOT NULL,
    fecha_limite date,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT cobros_programados_contrato_id_numero_mensualidad_key UNIQUE (contrato_id, numero_mensualidad),
    CONSTRAINT cobros_programados_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE contratos (
    id bigint NOT NULL AUTO_INCREMENT,
    numero_contrato varchar(30) NOT NULL,
    persona_id bigint NOT NULL,
    plan_id bigint NOT NULL,
    sucursal_id bigint,
    empleado_vendedor_id bigint,
    estado_id bigint NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_vencimiento date,
    precio_contratado numeric(12,2) NOT NULL,
    mensualidad_pactada numeric(10,2) NOT NULL,
    notas text,
    activo boolean DEFAULT true NOT NULL,
    deleted_at datetime(6),
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    frecuencia_pago varchar(15) DEFAULT 'MENSUAL' NOT NULL,
    mascota_nombre varchar(150),
    mascota_especie varchar(100),
    mascota_raza varchar(150),
    mascota_peso numeric(10,3),
    mascota_color_caracteristicas text,
    aportacion_diaria numeric(10,2),
    condiciones text,
    incremento_porcentual_aplicado smallint DEFAULT 0 NOT NULL,
    CONSTRAINT contratos_numero_contrato_key UNIQUE (numero_contrato),
    CONSTRAINT contratos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE detalle_servicio (
    id bigint NOT NULL AUTO_INCREMENT,
    servicio_id bigint NOT NULL,
    articulo_id bigint NOT NULL,
    cantidad smallint DEFAULT 1 NOT NULL,
    precio_unitario numeric(10,2),
    incluido_en_plan boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT detalle_servicio_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE documentos (
    id bigint NOT NULL AUTO_INCREMENT,
    contrato_id bigint,
    persona_id bigint,
    tipo_id bigint NOT NULL,
    nombre_archivo varchar(255) NOT NULL,
    ruta_almacenamiento text NOT NULL,
    mime_type varchar(100),
    tamano_bytes bigint,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT documentos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE empleados (
    id bigint NOT NULL AUTO_INCREMENT,
    persona_id bigint NOT NULL,
    sucursal_id bigint,
    num_empleado varchar(30),
    puesto varchar(150),
    fecha_ingreso date,
    fecha_baja date,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT empleados_num_empleado_key UNIQUE (num_empleado),
    CONSTRAINT empleados_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE estados_contrato (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT estados_contrato_clave_key UNIQUE (clave),
    CONSTRAINT estados_contrato_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE estados_pago (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT estados_pago_clave_key UNIQUE (clave),
    CONSTRAINT estados_pago_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE ine_scan_approvals (
    token_hash varchar(64) NOT NULL,
    persona_id bigint NOT NULL,
    image_sha256 varchar(64) NOT NULL,
    expires_at datetime(6) NOT NULL,
    consumed_at datetime(6),
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT ine_scan_approvals_pkey PRIMARY KEY (token_hash)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE metodos_pago (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT metodos_pago_clave_key UNIQUE (clave),
    CONSTRAINT metodos_pago_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE notificaciones (
    id bigint NOT NULL AUTO_INCREMENT,
    usuario_id bigint NOT NULL,
    tipo varchar(50) NOT NULL,
    titulo varchar(200) NOT NULL,
    cuerpo text,
    leida boolean DEFAULT false NOT NULL,
    canal varchar(30) DEFAULT 'APP' NOT NULL,
    enviada boolean DEFAULT false NOT NULL,
    fecha_envio datetime(6),
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    referencia_externa varchar(120),
    CONSTRAINT notificaciones_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE pagos (
    id bigint NOT NULL AUTO_INCREMENT,
    cobro_id bigint,
    contrato_id bigint NOT NULL,
    metodo_id bigint NOT NULL,
    monto_pagado numeric(10,2) NOT NULL,
    fecha_pago datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    referencia_externa varchar(200),
    notas text,
    registrado_por bigint,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT pagos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE parentescos (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT parentescos_clave_key UNIQUE (clave),
    CONSTRAINT parentescos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE personas (
    id bigint NOT NULL AUTO_INCREMENT,
    nombre varchar(100) NOT NULL,
    ap_paterno varchar(100) NOT NULL,
    ap_materno varchar(100),
    fecha_nacimiento date,
    sexo character(1),
    curp character(18),
    rfc varchar(13),
    telefono varchar(20),
    telefono_alt varchar(20),
    correo varchar(254),
    calle varchar(200),
    numero_ext varchar(20),
    numero_int varchar(20),
    colonia varchar(150),
    municipio varchar(150),
    estado varchar(100),
    codigo_postal character(5),
    pais varchar(100) DEFAULT 'México' NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    deleted_at datetime(6),
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    foto_url varchar(500) COMMENT 'URL pública del archivo de foto de perfil almacenado en el servidor FTP',
    whatsapp_opt_in boolean DEFAULT false NOT NULL,
    _uq_correo_activo varchar(254) GENERATED ALWAYS AS (CASE WHEN deleted_at IS NULL THEN correo ELSE NULL END) PERSISTENT,
    _uq_curp_activo varchar(18) GENERATED ALWAYS AS (CASE WHEN deleted_at IS NULL THEN RTRIM(curp) ELSE NULL END) PERSISTENT,
    CONSTRAINT personas_sexo_check CHECK ((sexo IN ('M','F','O'))),
    CONSTRAINT personas_pkey PRIMARY KEY (id),
    CONSTRAINT personas_rfc_key UNIQUE (rfc),
    CONSTRAINT uq_personas_correo_activo UNIQUE (_uq_correo_activo),
    CONSTRAINT uq_personas_curp_activo UNIQUE (_uq_curp_activo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE plan_articulos (
    plan_id bigint NOT NULL,
    articulo_id bigint NOT NULL,
    cantidad smallint DEFAULT 1 NOT NULL,
    modalidad varchar(20),
    CONSTRAINT plan_articulos_pkey PRIMARY KEY (plan_id, articulo_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE planes_funerarios (
    id bigint NOT NULL AUTO_INCREMENT,
    nombre varchar(150) NOT NULL,
    descripcion text,
    precio_total numeric(12,2) NOT NULL,
    mensualidad numeric(10,2) NOT NULL,
    duracion_meses smallint NOT NULL,
    numero_beneficiarios smallint DEFAULT 1 NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    tipo_plan varchar(20) DEFAULT 'HUMANOS' NOT NULL,
    porcentaje_extra_mascota numeric(5,2) DEFAULT 0 NOT NULL COMMENT 'Porcentaje de aumento sobre el precio base por cada mascota adicional (solo planes MASCOTAS).',
    aportacion_diaria numeric(10,2),
    condiciones text,
    incremento_porcentual_anual boolean DEFAULT false NOT NULL COMMENT 'Incremento anual porcentual para planes de previsión de humanos: 10% al cumplir 12 meses y 5% adicional por cada 12 meses siguientes.',
    CONSTRAINT planes_funerarios_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE recibos (
    id bigint NOT NULL AUTO_INCREMENT,
    pago_id bigint NOT NULL,
    folio_recibo varchar(50) NOT NULL,
    ruta_pdf text,
    enviado_correo boolean DEFAULT false NOT NULL,
    fecha_emision datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT recibos_folio_recibo_key UNIQUE (folio_recibo),
    CONSTRAINT recibos_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE roles (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT roles_clave_key UNIQUE (clave),
    CONSTRAINT roles_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE servicios_funerarios (
    id bigint NOT NULL AUTO_INCREMENT,
    contrato_id bigint NOT NULL,
    beneficiario_id bigint NOT NULL,
    sucursal_id bigint,
    empleado_responsable bigint,
    fecha_fallecimiento date NOT NULL,
    fecha_servicio date,
    lugar_servicio text,
    notas text,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT servicios_funerarios_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE sucursales (
    id bigint NOT NULL AUTO_INCREMENT,
    nombre varchar(150) NOT NULL,
    calle varchar(200),
    numero_ext varchar(20),
    numero_int varchar(20),
    colonia varchar(150),
    municipio varchar(150),
    estado varchar(100),
    codigo_postal character(5),
    pais varchar(100) DEFAULT 'México' NOT NULL,
    telefono varchar(20),
    correo varchar(254),
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT sucursales_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE tipos_documento (
    id bigint NOT NULL AUTO_INCREMENT,
    clave varchar(50) NOT NULL,
    nombre varchar(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT tipos_documento_clave_key UNIQUE (clave),
    CONSTRAINT tipos_documento_pkey PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE tokens_sesion (
    id bigint NOT NULL AUTO_INCREMENT,
    usuario_id bigint NOT NULL,
    token text DEFAULT (LOWER(HEX(RANDOM_BYTES(32)))) NOT NULL,
    tipo varchar(30) NOT NULL,
    expira_en datetime(6) NOT NULL,
    usado boolean DEFAULT false NOT NULL,
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    CONSTRAINT tokens_sesion_pkey PRIMARY KEY (id),
    CONSTRAINT tokens_sesion_token_key UNIQUE (token)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE usuarios (
    id bigint NOT NULL AUTO_INCREMENT,
    persona_id bigint NOT NULL,
    rol_id bigint NOT NULL,
    username varchar(100) NOT NULL,
    password_hash text NOT NULL,
    ultimo_acceso datetime(6),
    intentos_fallidos smallint DEFAULT 0 NOT NULL,
    bloqueado_hasta datetime(6),
    requiere_cambio_pw boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    deleted_at datetime(6),
    created_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    updated_at datetime(6) DEFAULT CURRENT_TIMESTAMP(6) NOT NULL,
    _uq_username_activo varchar(100) GENERATED ALWAYS AS (CASE WHEN deleted_at IS NULL THEN username ELSE NULL END) PERSISTENT,
    CONSTRAINT usuarios_pkey PRIMARY KEY (id),
    CONSTRAINT uq_usuarios_username_activo UNIQUE (_uq_username_activo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

INSERT INTO beneficiarios (`id`, `contrato_id`, `persona_id`, `parentesco_id`, `porcentaje_cobertura`, `es_titular`, `activo`, `created_at`, `updated_at`, `mascota_caracteristicas`, `mascota_foto_url`, `mascota_peso`, `mascota_raza`, `mascota_edad`) VALUES
(1, 12, 15, NULL, 100.00, 0, 1, '2026-12-17 19:57:26.354600', '2026-12-17 20:12:28.447561', 'Es hermoso', '/docs/12/beneficiarios/mascota-8ebcbb30-d491-4357-84e9-1d30a45c3b76.jpg', 40.000, 'Dalmata', 11),
(2, 13, 16, NULL, 100.00, 0, 1, '2026-12-17 20:13:08.646811', '2026-12-17 20:13:08.646811', 'es hermoso', '/docs/13/beneficiarios/mascota-c7e9db2b-88dd-42af-a7ca-706023029dc4.png', 12.000, 'dalmata', 1);

INSERT INTO catalogo_articulos (`id`, `categoria_id`, `nombre`, `descripcion`, `precio_unitario`, `activo`, `created_at`, `updated_at`) VALUES
(1, 5, 'Traslado local (hasta 30 km)', NULL, 1500.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 6, 'Servicio de cremación', NULL, 7000.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 5, 'Traslado foráneo', NULL, 5000.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 4, 'Uso de capilla 24 h', NULL, 3000.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 1, 'Ataúd metálico premium', NULL, 18000.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(6, 2, 'Urna de mármol', NULL, 4500.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(7, 2, 'Urna de madera grabada', NULL, 2800.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(8, 3, 'Arreglo floral premium', NULL, 2500.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(9, 1, 'Ataúd estándar de madera', NULL, 8500.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(10, 8, 'Gestión de acta de defunción', NULL, 1000.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(11, 3, 'Arreglo floral básico', NULL, 1200.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(12, 7, 'Embalsamado y preparación', NULL, 2500.00, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO categorias_articulo (`id`, `clave`, `nombre`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'ATAUD', 'Ataúd', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'URNA', 'Urna cremación', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'FLORES', 'Arreglos florales', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'CAPILLA', 'Servicio de capilla', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 'TRASLADO', 'Traslado / Transporte', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(6, 'CREMACION', 'Servicio de cremación', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(7, 'EMBALSAMADO', 'Embalsamado y preparación', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(8, 'TRAMITES', 'Trámites y documentación', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(9, 'ESQUELA', 'Esquela e impresos', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(10, 'OTRO', 'Otros servicios', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(1, 1, 1, '2026-10-17', 275.00, 1, '2026-10-27', '2026-10-17 00:56:29.751981', '2026-10-17 00:56:29.751981'),
(2, 1, 2, '2026-11-17', 275.00, 1, '2026-11-27', '2026-10-17 00:56:29.772049', '2026-10-17 00:56:29.772049'),
(3, 1, 3, '2026-12-17', 275.00, 1, '2026-12-27', '2026-10-17 00:56:29.775673', '2026-10-17 00:56:29.775673'),
(4, 1, 4, '2027-01-17', 275.00, 1, '2027-01-27', '2026-10-17 00:56:29.779391', '2026-10-17 00:56:29.779391'),
(5, 1, 5, '2027-02-17', 275.00, 1, '2027-02-27', '2026-10-17 00:56:29.783454', '2026-10-17 00:56:29.783454'),
(6, 1, 6, '2027-03-17', 275.00, 1, '2027-03-27', '2026-10-17 00:56:29.789587', '2026-10-17 00:56:29.789587'),
(7, 1, 7, '2027-04-17', 275.00, 1, '2027-04-27', '2026-10-17 00:56:29.796154', '2026-10-17 00:56:29.796154'),
(8, 1, 8, '2027-05-17', 275.00, 1, '2027-05-27', '2026-10-17 00:56:29.798492', '2026-10-17 00:56:29.798492'),
(9, 1, 9, '2027-06-17', 275.00, 1, '2027-06-27', '2026-10-17 00:56:29.802156', '2026-10-17 00:56:29.802156'),
(10, 1, 10, '2027-07-17', 275.00, 1, '2027-07-27', '2026-10-17 00:56:29.804336', '2026-10-17 00:56:29.804336'),
(11, 1, 11, '2027-08-17', 275.00, 1, '2027-08-27', '2026-10-17 00:56:29.807723', '2026-10-17 00:56:29.807723'),
(12, 1, 12, '2027-09-17', 275.00, 1, '2027-09-27', '2026-10-17 00:56:29.811253', '2026-10-17 00:56:29.811253'),
(13, 1, 13, '2027-10-17', 275.00, 1, '2027-10-27', '2026-10-17 00:56:29.815344', '2026-10-17 00:56:29.815344'),
(14, 1, 14, '2027-11-17', 275.00, 1, '2027-11-27', '2026-10-17 00:56:29.819507', '2026-10-17 00:56:29.819507'),
(15, 1, 15, '2027-12-17', 275.00, 1, '2027-12-27', '2026-10-17 00:56:29.822797', '2026-10-17 00:56:29.822797'),
(16, 1, 16, '2028-01-17', 275.00, 1, '2028-01-27', '2026-10-17 00:56:29.826737', '2026-10-17 00:56:29.826737'),
(17, 1, 17, '2028-02-17', 275.00, 1, '2028-02-27', '2026-10-17 00:56:29.831103', '2026-10-17 00:56:29.831103'),
(18, 1, 18, '2028-03-17', 275.00, 1, '2028-03-27', '2026-10-17 00:56:29.833989', '2026-10-17 00:56:29.833989'),
(19, 1, 19, '2028-04-17', 275.00, 1, '2028-04-27', '2026-10-17 00:56:29.839287', '2026-10-17 00:56:29.839287'),
(20, 1, 20, '2028-05-17', 275.00, 1, '2028-05-27', '2026-10-17 00:56:29.842718', '2026-10-17 00:56:29.842718'),
(21, 1, 21, '2028-06-17', 275.00, 1, '2028-06-27', '2026-10-17 00:56:29.845715', '2026-10-17 00:56:29.845715'),
(22, 1, 22, '2028-07-17', 275.00, 1, '2028-07-27', '2026-10-17 00:56:29.847814', '2026-10-17 00:56:29.847814'),
(23, 1, 23, '2028-08-17', 275.00, 1, '2028-08-27', '2026-10-17 00:56:29.849796', '2026-10-17 00:56:29.849796'),
(24, 1, 24, '2028-09-17', 275.00, 1, '2028-09-27', '2026-10-17 00:56:29.852456', '2026-10-17 00:56:29.852456'),
(25, 1, 25, '2028-10-17', 275.00, 1, '2028-10-27', '2026-10-17 00:56:29.855986', '2026-10-17 00:56:29.855986'),
(26, 1, 26, '2028-11-17', 275.00, 1, '2028-11-27', '2026-10-17 00:56:29.859585', '2026-10-17 00:56:29.859585'),
(27, 1, 27, '2028-12-17', 275.00, 1, '2028-12-27', '2026-10-17 00:56:29.862662', '2026-10-17 00:56:29.862662'),
(28, 1, 28, '2029-01-17', 275.00, 1, '2029-01-27', '2026-10-17 00:56:29.864559', '2026-10-17 00:56:29.864559'),
(29, 1, 29, '2029-02-17', 275.00, 1, '2029-02-27', '2026-10-17 00:56:29.867616', '2026-10-17 00:56:29.867616'),
(30, 1, 30, '2029-03-17', 275.00, 1, '2029-03-27', '2026-10-17 00:56:29.869958', '2026-10-17 00:56:29.869958'),
(31, 1, 31, '2029-04-17', 275.00, 1, '2029-04-27', '2026-10-17 00:56:29.874181', '2026-10-17 00:56:29.874181'),
(32, 1, 32, '2029-05-17', 275.00, 1, '2029-05-27', '2026-10-17 00:56:29.878703', '2026-10-17 00:56:29.878703'),
(33, 1, 33, '2029-06-17', 275.00, 1, '2029-06-27', '2026-10-17 00:56:29.882457', '2026-10-17 00:56:29.882457'),
(34, 1, 34, '2029-07-17', 275.00, 1, '2029-07-27', '2026-10-17 00:56:29.885128', '2026-10-17 00:56:29.885128'),
(35, 1, 35, '2029-08-17', 275.00, 1, '2029-08-27', '2026-10-17 00:56:29.888050', '2026-10-17 00:56:29.888050'),
(36, 1, 36, '2029-09-17', 275.00, 1, '2029-09-27', '2026-10-17 00:56:29.890349', '2026-10-17 00:56:29.890349'),
(37, 1, 37, '2029-10-17', 275.00, 1, '2029-10-27', '2026-10-17 00:56:29.894696', '2026-10-17 00:56:29.894696'),
(38, 1, 38, '2029-11-17', 275.00, 1, '2029-11-27', '2026-10-17 00:56:29.896505', '2026-10-17 00:56:29.896505'),
(39, 1, 39, '2029-12-17', 275.00, 1, '2029-12-27', '2026-10-17 00:56:29.899443', '2026-10-17 00:56:29.899443'),
(40, 1, 40, '2030-01-17', 275.00, 1, '2030-01-27', '2026-10-17 00:56:29.901492', '2026-10-17 00:56:29.901492'),
(41, 1, 41, '2030-02-17', 275.00, 1, '2030-02-27', '2026-10-17 00:56:29.903619', '2026-10-17 00:56:29.903619'),
(42, 1, 42, '2030-03-17', 275.00, 1, '2030-03-27', '2026-10-17 00:56:29.905911', '2026-10-17 00:56:29.905911'),
(43, 1, 43, '2030-04-17', 275.00, 1, '2030-04-27', '2026-10-17 00:56:29.908991', '2026-10-17 00:56:29.908991'),
(44, 1, 44, '2030-05-17', 275.00, 1, '2030-05-27', '2026-10-17 00:56:29.911788', '2026-10-17 00:56:29.911788'),
(45, 1, 45, '2030-06-17', 275.00, 1, '2030-06-27', '2026-10-17 00:56:29.914969', '2026-10-17 00:56:29.914969'),
(46, 1, 46, '2030-07-17', 275.00, 1, '2030-07-27', '2026-10-17 00:56:29.918166', '2026-10-17 00:56:29.918166'),
(47, 1, 47, '2030-08-17', 275.00, 1, '2030-08-27', '2026-10-17 00:56:29.920229', '2026-10-17 00:56:29.920229'),
(48, 1, 48, '2030-09-17', 275.00, 1, '2030-09-27', '2026-10-17 00:56:29.923476', '2026-10-17 00:56:29.923476'),
(49, 1, 49, '2030-10-17', 275.00, 1, '2030-10-27', '2026-10-17 00:56:29.925297', '2026-10-17 00:56:29.925297'),
(50, 1, 50, '2030-11-17', 275.00, 1, '2030-11-27', '2026-10-17 00:56:29.928188', '2026-10-17 00:56:29.928188'),
(51, 1, 51, '2030-12-17', 275.00, 1, '2030-12-27', '2026-10-17 00:56:29.929811', '2026-10-17 00:56:29.929811'),
(52, 1, 52, '2031-01-17', 275.00, 1, '2031-01-27', '2026-10-17 00:56:29.932593', '2026-10-17 00:56:29.932593'),
(53, 1, 53, '2031-02-17', 275.00, 1, '2031-02-27', '2026-10-17 00:56:29.934336', '2026-10-17 00:56:29.934336'),
(54, 1, 54, '2031-03-17', 275.00, 1, '2031-03-27', '2026-10-17 00:56:29.937128', '2026-10-17 00:56:29.937128'),
(55, 1, 55, '2031-04-17', 275.00, 1, '2031-04-27', '2026-10-17 00:56:29.938817', '2026-10-17 00:56:29.938817'),
(56, 1, 56, '2031-05-17', 275.00, 1, '2031-05-27', '2026-10-17 00:56:29.941807', '2026-10-17 00:56:29.941807'),
(57, 1, 57, '2031-06-17', 275.00, 1, '2031-06-27', '2026-10-17 00:56:29.944048', '2026-10-17 00:56:29.944048'),
(58, 1, 58, '2031-07-17', 275.00, 1, '2031-07-27', '2026-10-17 00:56:29.946790', '2026-10-17 00:56:29.946790'),
(59, 1, 59, '2031-08-17', 275.00, 1, '2031-08-27', '2026-10-17 00:56:29.948599', '2026-10-17 00:56:29.948599'),
(60, 1, 60, '2031-09-17', 275.00, 1, '2031-09-27', '2026-10-17 00:56:29.950427', '2026-10-17 00:56:29.950427'),
(61, 1, 61, '2031-10-17', 275.00, 1, '2031-10-27', '2026-10-17 00:56:29.953604', '2026-10-17 00:56:29.953604'),
(62, 1, 62, '2031-11-17', 275.00, 1, '2031-11-27', '2026-10-17 00:56:29.956788', '2026-10-17 00:56:29.956788'),
(63, 1, 63, '2031-12-17', 275.00, 1, '2031-12-27', '2026-10-17 00:56:29.959834', '2026-10-17 00:56:29.959834'),
(64, 1, 64, '2032-01-17', 275.00, 1, '2032-01-27', '2026-10-17 00:56:29.962900', '2026-10-17 00:56:29.962900'),
(65, 1, 65, '2032-02-17', 275.00, 1, '2032-02-27', '2026-10-17 00:56:29.964678', '2026-10-17 00:56:29.964678'),
(66, 1, 66, '2032-03-17', 275.00, 1, '2032-03-27', '2026-10-17 00:56:29.966360', '2026-10-17 00:56:29.966360'),
(67, 1, 67, '2032-04-17', 275.00, 1, '2032-04-27', '2026-10-17 00:56:29.967939', '2026-10-17 00:56:29.967939'),
(68, 1, 68, '2032-05-17', 275.00, 1, '2032-05-27', '2026-10-17 00:56:29.969966', '2026-10-17 00:56:29.969966'),
(69, 1, 69, '2032-06-17', 275.00, 1, '2032-06-27', '2026-10-17 00:56:29.972355', '2026-10-17 00:56:29.972355'),
(70, 1, 70, '2032-07-17', 275.00, 1, '2032-07-27', '2026-10-17 00:56:29.975119', '2026-10-17 00:56:29.975119'),
(71, 1, 71, '2032-08-17', 275.00, 1, '2032-08-27', '2026-10-17 00:56:29.977564', '2026-10-17 00:56:29.977564'),
(72, 1, 72, '2032-09-17', 275.00, 1, '2032-09-27', '2026-10-17 00:56:29.980639', '2026-10-17 00:56:29.980639'),
(73, 1, 73, '2032-10-17', 275.00, 1, '2032-10-27', '2026-10-17 00:56:29.982537', '2026-10-17 00:56:29.982537'),
(74, 1, 74, '2032-11-17', 275.00, 1, '2032-11-27', '2026-10-17 00:56:29.985605', '2026-10-17 00:56:29.985605'),
(75, 1, 75, '2032-12-17', 275.00, 1, '2032-12-27', '2026-10-17 00:56:29.987435', '2026-10-17 00:56:29.987435'),
(76, 1, 76, '2033-01-17', 275.00, 1, '2033-01-27', '2026-10-17 00:56:29.990434', '2026-10-17 00:56:29.990434'),
(77, 1, 77, '2033-02-17', 275.00, 1, '2033-02-27', '2026-10-17 00:56:29.992265', '2026-10-17 00:56:29.992265'),
(78, 1, 78, '2033-03-17', 275.00, 1, '2033-03-27', '2026-10-17 00:56:29.995115', '2026-10-17 00:56:29.995115'),
(79, 1, 79, '2033-04-17', 275.00, 1, '2033-04-27', '2026-10-17 00:56:29.996452', '2026-10-17 00:56:29.996452'),
(80, 1, 80, '2033-05-17', 275.00, 1, '2033-05-27', '2026-10-17 00:56:29.998989', '2026-10-17 00:56:29.998989'),
(81, 2, 1, '2026-10-24', 300.00, 1, '2026-11-03', '2026-10-24 16:13:10.350725', '2026-10-24 16:13:10.350725'),
(82, 2, 2, '2026-11-24', 300.00, 1, '2026-12-04', '2026-10-24 16:13:10.356025', '2026-10-24 16:13:10.356025'),
(83, 2, 3, '2026-12-24', 300.00, 1, '2027-01-03', '2026-10-24 16:13:10.359228', '2026-10-24 16:13:10.359228'),
(84, 2, 4, '2027-01-24', 300.00, 1, '2027-02-03', '2026-10-24 16:13:10.362037', '2026-10-24 16:13:10.362037'),
(85, 2, 5, '2027-02-24', 300.00, 1, '2027-03-06', '2026-10-24 16:13:10.364373', '2026-10-24 16:13:10.364373'),
(86, 2, 6, '2027-03-24', 300.00, 1, '2027-04-03', '2026-10-24 16:13:10.369850', '2026-10-24 16:13:10.369850'),
(87, 2, 7, '2027-04-24', 300.00, 1, '2027-05-04', '2026-10-24 16:13:10.372170', '2026-10-24 16:13:10.372170'),
(88, 2, 8, '2027-05-24', 300.00, 1, '2027-06-03', '2026-10-24 16:13:10.374606', '2026-10-24 16:13:10.374606'),
(89, 2, 9, '2027-06-24', 300.00, 1, '2027-07-04', '2026-10-24 16:13:10.376548', '2026-10-24 16:13:10.376548'),
(90, 2, 10, '2027-07-24', 300.00, 1, '2027-08-03', '2026-10-24 16:13:10.380021', '2026-10-24 16:13:10.380021'),
(91, 2, 11, '2027-08-24', 300.00, 1, '2027-09-03', '2026-10-24 16:13:10.381871', '2026-10-24 16:13:10.381871'),
(92, 2, 12, '2027-09-24', 300.00, 1, '2027-10-04', '2026-10-24 16:13:10.383546', '2026-10-24 16:13:10.383546'),
(93, 2, 13, '2027-10-24', 300.00, 1, '2027-11-03', '2026-10-24 16:13:10.385619', '2026-10-24 16:13:10.385619'),
(94, 2, 14, '2027-11-24', 300.00, 1, '2027-12-04', '2026-10-24 16:13:10.387292', '2026-10-24 16:13:10.387292'),
(95, 2, 15, '2027-12-24', 300.00, 1, '2028-01-03', '2026-10-24 16:13:10.389116', '2026-10-24 16:13:10.389116'),
(96, 2, 16, '2028-01-24', 300.00, 1, '2028-02-03', '2026-10-24 16:13:10.391128', '2026-10-24 16:13:10.391128'),
(97, 2, 17, '2028-02-24', 300.00, 1, '2028-03-05', '2026-10-24 16:13:10.393584', '2026-10-24 16:13:10.393584'),
(98, 2, 18, '2028-03-24', 300.00, 1, '2028-04-03', '2026-10-24 16:13:10.396163', '2026-10-24 16:13:10.396163'),
(99, 2, 19, '2028-04-24', 300.00, 1, '2028-05-04', '2026-10-24 16:13:10.400613', '2026-10-24 16:13:10.400613'),
(100, 2, 20, '2028-05-24', 300.00, 1, '2028-06-03', '2026-10-24 16:13:10.402491', '2026-10-24 16:13:10.402491');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(101, 2, 21, '2028-06-24', 300.00, 1, '2028-07-04', '2026-10-24 16:13:10.404342', '2026-10-24 16:13:10.404342'),
(102, 2, 22, '2028-07-24', 300.00, 1, '2028-08-03', '2026-10-24 16:13:10.405873', '2026-10-24 16:13:10.405873'),
(103, 2, 23, '2028-08-24', 300.00, 1, '2028-09-03', '2026-10-24 16:13:10.407778', '2026-10-24 16:13:10.407778'),
(104, 2, 24, '2028-09-24', 300.00, 1, '2028-10-04', '2026-10-24 16:13:10.409747', '2026-10-24 16:13:10.409747'),
(105, 2, 25, '2028-10-24', 300.00, 1, '2028-11-03', '2026-10-24 16:13:10.411927', '2026-10-24 16:13:10.411927'),
(106, 2, 26, '2028-11-24', 300.00, 1, '2028-12-04', '2026-10-24 16:13:10.414625', '2026-10-24 16:13:10.414625'),
(107, 2, 27, '2028-12-24', 300.00, 1, '2029-01-03', '2026-10-24 16:13:10.416794', '2026-10-24 16:13:10.416794'),
(108, 2, 28, '2029-01-24', 300.00, 1, '2029-02-03', '2026-10-24 16:13:10.418463', '2026-10-24 16:13:10.418463'),
(109, 2, 29, '2029-02-24', 300.00, 1, '2029-03-06', '2026-10-24 16:13:10.420174', '2026-10-24 16:13:10.420174'),
(110, 2, 30, '2029-03-24', 300.00, 1, '2029-04-03', '2026-10-24 16:13:10.421799', '2026-10-24 16:13:10.421799'),
(111, 2, 31, '2029-04-24', 300.00, 1, '2029-05-04', '2026-10-24 16:13:10.423387', '2026-10-24 16:13:10.423387'),
(112, 2, 32, '2029-05-24', 300.00, 1, '2029-06-03', '2026-10-24 16:13:10.425320', '2026-10-24 16:13:10.425320'),
(113, 2, 33, '2029-06-24', 300.00, 1, '2029-07-04', '2026-10-24 16:13:10.427074', '2026-10-24 16:13:10.427074'),
(114, 2, 34, '2029-07-24', 300.00, 1, '2029-08-03', '2026-10-24 16:13:10.428947', '2026-10-24 16:13:10.428947'),
(115, 2, 35, '2029-08-24', 300.00, 1, '2029-09-03', '2026-10-24 16:13:10.431466', '2026-10-24 16:13:10.431466'),
(116, 2, 36, '2029-09-24', 300.00, 1, '2029-10-04', '2026-10-24 16:13:10.434374', '2026-10-24 16:13:10.434374'),
(117, 2, 37, '2029-10-24', 300.00, 1, '2029-11-03', '2026-10-24 16:13:10.436050', '2026-10-24 16:13:10.436050'),
(118, 2, 38, '2029-11-24', 300.00, 1, '2029-12-04', '2026-10-24 16:13:10.438006', '2026-10-24 16:13:10.438006'),
(119, 2, 39, '2029-12-24', 300.00, 1, '2030-01-03', '2026-10-24 16:13:10.440064', '2026-10-24 16:13:10.440064'),
(120, 2, 40, '2030-01-24', 300.00, 1, '2030-02-03', '2026-10-24 16:13:10.442607', '2026-10-24 16:13:10.442607'),
(121, 2, 41, '2030-02-24', 300.00, 1, '2030-03-06', '2026-10-24 16:13:10.445219', '2026-10-24 16:13:10.445219'),
(122, 2, 42, '2030-03-24', 300.00, 1, '2030-04-03', '2026-10-24 16:13:10.447162', '2026-10-24 16:13:10.447162'),
(123, 2, 43, '2030-04-24', 300.00, 1, '2030-05-04', '2026-10-24 16:13:10.449064', '2026-10-24 16:13:10.449064'),
(124, 2, 44, '2030-05-24', 300.00, 1, '2030-06-03', '2026-10-24 16:13:10.450541', '2026-10-24 16:13:10.450541'),
(125, 2, 45, '2030-06-24', 300.00, 1, '2030-07-04', '2026-10-24 16:13:10.451929', '2026-10-24 16:13:10.451929'),
(126, 2, 46, '2030-07-24', 300.00, 1, '2030-08-03', '2026-10-24 16:13:10.453531', '2026-10-24 16:13:10.453531'),
(127, 2, 47, '2030-08-24', 300.00, 1, '2030-09-03', '2026-10-24 16:13:10.456335', '2026-10-24 16:13:10.456335'),
(128, 2, 48, '2030-09-24', 300.00, 1, '2030-10-04', '2026-10-24 16:13:10.458435', '2026-10-24 16:13:10.458435'),
(129, 2, 49, '2030-10-24', 300.00, 1, '2030-11-03', '2026-10-24 16:13:10.460234', '2026-10-24 16:13:10.460234'),
(130, 2, 50, '2030-11-24', 300.00, 1, '2030-12-04', '2026-10-24 16:13:10.462049', '2026-10-24 16:13:10.462049'),
(131, 2, 51, '2030-12-24', 300.00, 1, '2031-01-03', '2026-10-24 16:13:10.464135', '2026-10-24 16:13:10.464135'),
(132, 2, 52, '2031-01-24', 300.00, 1, '2031-02-03', '2026-10-24 16:13:10.465955', '2026-10-24 16:13:10.465955'),
(133, 2, 53, '2031-02-24', 300.00, 1, '2031-03-06', '2026-10-24 16:13:10.467427', '2026-10-24 16:13:10.467427'),
(134, 2, 54, '2031-03-24', 300.00, 1, '2031-04-03', '2026-10-24 16:13:10.469837', '2026-10-24 16:13:10.469837'),
(135, 2, 55, '2031-04-24', 300.00, 1, '2031-05-04', '2026-10-24 16:13:10.472062', '2026-10-24 16:13:10.472062'),
(136, 2, 56, '2031-05-24', 300.00, 1, '2031-06-03', '2026-10-24 16:13:10.476104', '2026-10-24 16:13:10.476104'),
(137, 2, 57, '2031-06-24', 300.00, 1, '2031-07-04', '2026-10-24 16:13:10.478010', '2026-10-24 16:13:10.478010'),
(138, 2, 58, '2031-07-24', 300.00, 1, '2031-08-03', '2026-10-24 16:13:10.479989', '2026-10-24 16:13:10.479989'),
(139, 2, 59, '2031-08-24', 300.00, 1, '2031-09-03', '2026-10-24 16:13:10.482020', '2026-10-24 16:13:10.482020'),
(140, 2, 60, '2031-09-24', 300.00, 1, '2031-10-04', '2026-10-24 16:13:10.483959', '2026-10-24 16:13:10.483959'),
(141, 3, 1, '2026-10-24', 275.00, 1, '2026-11-03', '2026-10-24 16:23:35.645955', '2026-10-24 16:23:35.645955'),
(142, 3, 2, '2026-11-24', 275.00, 1, '2026-12-04', '2026-10-24 16:23:35.650183', '2026-10-24 16:23:35.650183'),
(143, 3, 3, '2026-12-24', 275.00, 1, '2027-01-03', '2026-10-24 16:23:35.652398', '2026-10-24 16:23:35.652398'),
(144, 3, 4, '2027-01-24', 275.00, 1, '2027-02-03', '2026-10-24 16:23:35.655157', '2026-10-24 16:23:35.655157'),
(145, 3, 5, '2027-02-24', 275.00, 1, '2027-03-06', '2026-10-24 16:23:35.657527', '2026-10-24 16:23:35.657527'),
(146, 3, 6, '2027-03-24', 275.00, 1, '2027-04-03', '2026-10-24 16:23:35.659727', '2026-10-24 16:23:35.659727'),
(147, 3, 7, '2027-04-24', 275.00, 1, '2027-05-04', '2026-10-24 16:23:35.662761', '2026-10-24 16:23:35.662761'),
(148, 3, 8, '2027-05-24', 275.00, 1, '2027-06-03', '2026-10-24 16:23:35.664914', '2026-10-24 16:23:35.664914'),
(149, 3, 9, '2027-06-24', 275.00, 1, '2027-07-04', '2026-10-24 16:23:35.666948', '2026-10-24 16:23:35.666948'),
(150, 3, 10, '2027-07-24', 275.00, 1, '2027-08-03', '2026-10-24 16:23:35.668712', '2026-10-24 16:23:35.668712'),
(151, 3, 11, '2027-08-24', 275.00, 1, '2027-09-03', '2026-10-24 16:23:35.670518', '2026-10-24 16:23:35.670518'),
(152, 3, 12, '2027-09-24', 275.00, 1, '2027-10-04', '2026-10-24 16:23:35.672422', '2026-10-24 16:23:35.672422'),
(153, 3, 13, '2027-10-24', 275.00, 1, '2027-11-03', '2026-10-24 16:23:35.674745', '2026-10-24 16:23:35.674745'),
(154, 3, 14, '2027-11-24', 275.00, 1, '2027-12-04', '2026-10-24 16:23:35.676620', '2026-10-24 16:23:35.676620'),
(155, 3, 15, '2027-12-24', 275.00, 1, '2028-01-03', '2026-10-24 16:23:35.682444', '2026-10-24 16:23:35.682444'),
(156, 3, 16, '2028-01-24', 275.00, 1, '2028-02-03', '2026-10-24 16:23:35.684944', '2026-10-24 16:23:35.684944'),
(157, 3, 17, '2028-02-24', 275.00, 1, '2028-03-05', '2026-10-24 16:23:35.687018', '2026-10-24 16:23:35.687018'),
(158, 3, 18, '2028-03-24', 275.00, 1, '2028-04-03', '2026-10-24 16:23:35.688939', '2026-10-24 16:23:35.688939'),
(159, 3, 19, '2028-04-24', 275.00, 1, '2028-05-04', '2026-10-24 16:23:35.690958', '2026-10-24 16:23:35.690958'),
(160, 3, 20, '2028-05-24', 275.00, 1, '2028-06-03', '2026-10-24 16:23:35.693210', '2026-10-24 16:23:35.693210'),
(161, 3, 21, '2028-06-24', 275.00, 1, '2028-07-04', '2026-10-24 16:23:35.696195', '2026-10-24 16:23:35.696195'),
(162, 3, 22, '2028-07-24', 275.00, 1, '2028-08-03', '2026-10-24 16:23:35.699534', '2026-10-24 16:23:35.699534'),
(163, 3, 23, '2028-08-24', 275.00, 1, '2028-09-03', '2026-10-24 16:23:35.701853', '2026-10-24 16:23:35.701853'),
(164, 3, 24, '2028-09-24', 275.00, 1, '2028-10-04', '2026-10-24 16:23:35.703777', '2026-10-24 16:23:35.703777'),
(165, 3, 25, '2028-10-24', 275.00, 1, '2028-11-03', '2026-10-24 16:23:35.705636', '2026-10-24 16:23:35.705636'),
(166, 3, 26, '2028-11-24', 275.00, 1, '2028-12-04', '2026-10-24 16:23:35.708196', '2026-10-24 16:23:35.708196'),
(167, 3, 27, '2028-12-24', 275.00, 1, '2029-01-03', '2026-10-24 16:23:35.710748', '2026-10-24 16:23:35.710748'),
(168, 3, 28, '2029-01-24', 275.00, 1, '2029-02-03', '2026-10-24 16:23:35.714616', '2026-10-24 16:23:35.714616'),
(169, 3, 29, '2029-02-24', 275.00, 1, '2029-03-06', '2026-10-24 16:23:35.720629', '2026-10-24 16:23:35.720629'),
(170, 3, 30, '2029-03-24', 275.00, 1, '2029-04-03', '2026-10-24 16:23:35.723854', '2026-10-24 16:23:35.723854'),
(171, 3, 31, '2029-04-24', 275.00, 1, '2029-05-04', '2026-10-24 16:23:35.726820', '2026-10-24 16:23:35.726820'),
(172, 3, 32, '2029-05-24', 275.00, 1, '2029-06-03', '2026-10-24 16:23:35.730762', '2026-10-24 16:23:35.730762'),
(173, 3, 33, '2029-06-24', 275.00, 1, '2029-07-04', '2026-10-24 16:23:35.734201', '2026-10-24 16:23:35.734201'),
(174, 3, 34, '2029-07-24', 275.00, 1, '2029-08-03', '2026-10-24 16:23:35.736620', '2026-10-24 16:23:35.736620'),
(175, 3, 35, '2029-08-24', 275.00, 1, '2029-09-03', '2026-10-24 16:23:35.740038', '2026-10-24 16:23:35.740038'),
(176, 3, 36, '2029-09-24', 275.00, 1, '2029-10-04', '2026-10-24 16:23:35.742192', '2026-10-24 16:23:35.742192'),
(177, 3, 37, '2029-10-24', 275.00, 1, '2029-11-03', '2026-10-24 16:23:35.747210', '2026-10-24 16:23:35.747210'),
(178, 3, 38, '2029-11-24', 275.00, 1, '2029-12-04', '2026-10-24 16:23:35.752096', '2026-10-24 16:23:35.752096'),
(179, 3, 39, '2029-12-24', 275.00, 1, '2030-01-03', '2026-10-24 16:23:35.754830', '2026-10-24 16:23:35.754830'),
(180, 3, 40, '2030-01-24', 275.00, 1, '2030-02-03', '2026-10-24 16:23:35.757132', '2026-10-24 16:23:35.757132'),
(181, 3, 41, '2030-02-24', 275.00, 1, '2030-03-06', '2026-10-24 16:23:35.760632', '2026-10-24 16:23:35.760632'),
(182, 3, 42, '2030-03-24', 275.00, 1, '2030-04-03', '2026-10-24 16:23:35.763119', '2026-10-24 16:23:35.763119'),
(183, 3, 43, '2030-04-24', 275.00, 1, '2030-05-04', '2026-10-24 16:23:35.767475', '2026-10-24 16:23:35.767475'),
(184, 3, 44, '2030-05-24', 275.00, 1, '2030-06-03', '2026-10-24 16:23:35.769802', '2026-10-24 16:23:35.769802'),
(185, 3, 45, '2030-06-24', 275.00, 1, '2030-07-04', '2026-10-24 16:23:35.771958', '2026-10-24 16:23:35.771958'),
(186, 3, 46, '2030-07-24', 275.00, 1, '2030-08-03', '2026-10-24 16:23:35.774330', '2026-10-24 16:23:35.774330'),
(187, 3, 47, '2030-08-24', 275.00, 1, '2030-09-03', '2026-10-24 16:23:35.776836', '2026-10-24 16:23:35.776836'),
(188, 3, 48, '2030-09-24', 275.00, 1, '2030-10-04', '2026-10-24 16:23:35.781745', '2026-10-24 16:23:35.781745'),
(189, 3, 49, '2030-10-24', 275.00, 1, '2030-11-03', '2026-10-24 16:23:35.787452', '2026-10-24 16:23:35.787452'),
(190, 3, 50, '2030-11-24', 275.00, 1, '2030-12-04', '2026-10-24 16:23:35.790961', '2026-10-24 16:23:35.790961'),
(191, 3, 51, '2030-12-24', 275.00, 1, '2031-01-03', '2026-10-24 16:23:35.794707', '2026-10-24 16:23:35.794707'),
(192, 3, 52, '2031-01-24', 275.00, 1, '2031-02-03', '2026-10-24 16:23:35.797118', '2026-10-24 16:23:35.797118'),
(193, 3, 53, '2031-02-24', 275.00, 1, '2031-03-06', '2026-10-24 16:23:35.799132', '2026-10-24 16:23:35.799132'),
(194, 3, 54, '2031-03-24', 275.00, 1, '2031-04-03', '2026-10-24 16:23:35.800881', '2026-10-24 16:23:35.800881'),
(195, 3, 55, '2031-04-24', 275.00, 1, '2031-05-04', '2026-10-24 16:23:35.802795', '2026-10-24 16:23:35.802795'),
(196, 3, 56, '2031-05-24', 275.00, 1, '2031-06-03', '2026-10-24 16:23:35.804463', '2026-10-24 16:23:35.804463'),
(197, 3, 57, '2031-06-24', 275.00, 1, '2031-07-04', '2026-10-24 16:23:35.806749', '2026-10-24 16:23:35.806749'),
(198, 3, 58, '2031-07-24', 275.00, 1, '2031-08-03', '2026-10-24 16:23:35.809224', '2026-10-24 16:23:35.809224'),
(199, 3, 59, '2031-08-24', 275.00, 1, '2031-09-03', '2026-10-24 16:23:35.811560', '2026-10-24 16:23:35.811560'),
(200, 3, 60, '2031-09-24', 275.00, 1, '2031-10-04', '2026-10-24 16:23:35.813703', '2026-10-24 16:23:35.813703');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(201, 3, 61, '2031-10-24', 275.00, 1, '2031-11-03', '2026-10-24 16:23:35.815450', '2026-10-24 16:23:35.815450'),
(202, 3, 62, '2031-11-24', 275.00, 1, '2031-12-04', '2026-10-24 16:23:35.816952', '2026-10-24 16:23:35.816952'),
(203, 3, 63, '2031-12-24', 275.00, 1, '2032-01-03', '2026-10-24 16:23:35.818750', '2026-10-24 16:23:35.818750'),
(204, 3, 64, '2032-01-24', 275.00, 1, '2032-02-03', '2026-10-24 16:23:35.821300', '2026-10-24 16:23:35.821300'),
(205, 3, 65, '2032-02-24', 275.00, 1, '2032-03-05', '2026-10-24 16:23:35.823067', '2026-10-24 16:23:35.823067'),
(206, 3, 66, '2032-03-24', 275.00, 1, '2032-04-03', '2026-10-24 16:23:35.824795', '2026-10-24 16:23:35.824795'),
(207, 3, 67, '2032-04-24', 275.00, 1, '2032-05-04', '2026-10-24 16:23:35.826529', '2026-10-24 16:23:35.826529'),
(208, 3, 68, '2032-05-24', 275.00, 1, '2032-06-03', '2026-10-24 16:23:35.828179', '2026-10-24 16:23:35.828179'),
(209, 3, 69, '2032-06-24', 275.00, 1, '2032-07-04', '2026-10-24 16:23:35.830114', '2026-10-24 16:23:35.830114'),
(210, 3, 70, '2032-07-24', 275.00, 1, '2032-08-03', '2026-10-24 16:23:35.831688', '2026-10-24 16:23:35.831688'),
(211, 3, 71, '2032-08-24', 275.00, 1, '2032-09-03', '2026-10-24 16:23:35.833051', '2026-10-24 16:23:35.833051'),
(212, 3, 72, '2032-09-24', 275.00, 1, '2032-10-04', '2026-10-24 16:23:35.834572', '2026-10-24 16:23:35.834572'),
(213, 3, 73, '2032-10-24', 275.00, 1, '2032-11-03', '2026-10-24 16:23:35.836004', '2026-10-24 16:23:35.836004'),
(214, 3, 74, '2032-11-24', 275.00, 1, '2032-12-04', '2026-10-24 16:23:35.837479', '2026-10-24 16:23:35.837479'),
(215, 3, 75, '2032-12-24', 275.00, 1, '2033-01-03', '2026-10-24 16:23:35.838882', '2026-10-24 16:23:35.838882'),
(216, 3, 76, '2033-01-24', 275.00, 1, '2033-02-03', '2026-10-24 16:23:35.840531', '2026-10-24 16:23:35.840531'),
(217, 3, 77, '2033-02-24', 275.00, 1, '2033-03-06', '2026-10-24 16:23:35.842064', '2026-10-24 16:23:35.842064'),
(218, 3, 78, '2033-03-24', 275.00, 1, '2033-04-03', '2026-10-24 16:23:35.843592', '2026-10-24 16:23:35.843592'),
(219, 3, 79, '2033-04-24', 275.00, 1, '2033-05-04', '2026-10-24 16:23:35.845245', '2026-10-24 16:23:35.845245'),
(220, 3, 80, '2033-05-24', 275.00, 1, '2033-06-03', '2026-10-24 16:23:35.847113', '2026-10-24 16:23:35.847113'),
(221, 4, 1, '2026-10-24', 300.00, 1, '2026-11-03', '2026-10-24 16:30:23.299698', '2026-10-24 16:30:23.299698'),
(222, 4, 2, '2026-11-24', 300.00, 1, '2026-12-04', '2026-10-24 16:30:23.306520', '2026-10-24 16:30:23.306520'),
(223, 4, 3, '2026-12-24', 300.00, 1, '2027-01-03', '2026-10-24 16:30:23.308477', '2026-10-24 16:30:23.308477'),
(224, 4, 4, '2027-01-24', 300.00, 1, '2027-02-03', '2026-10-24 16:30:23.310239', '2026-10-24 16:30:23.310239'),
(225, 4, 5, '2027-02-24', 300.00, 1, '2027-03-06', '2026-10-24 16:30:23.312257', '2026-10-24 16:30:23.312257'),
(226, 4, 6, '2027-03-24', 300.00, 1, '2027-04-03', '2026-10-24 16:30:23.314234', '2026-10-24 16:30:23.314234'),
(227, 4, 7, '2027-04-24', 300.00, 1, '2027-05-04', '2026-10-24 16:30:23.316652', '2026-10-24 16:30:23.316652'),
(228, 4, 8, '2027-05-24', 300.00, 1, '2027-06-03', '2026-10-24 16:30:23.318580', '2026-10-24 16:30:23.318580'),
(229, 4, 9, '2027-06-24', 300.00, 1, '2027-07-04', '2026-10-24 16:30:23.319961', '2026-10-24 16:30:23.319961'),
(230, 4, 10, '2027-07-24', 300.00, 1, '2027-08-03', '2026-10-24 16:30:23.323006', '2026-10-24 16:30:23.323006'),
(231, 4, 11, '2027-08-24', 300.00, 1, '2027-09-03', '2026-10-24 16:30:23.325022', '2026-10-24 16:30:23.325022'),
(232, 4, 12, '2027-09-24', 300.00, 1, '2027-10-04', '2026-10-24 16:30:23.326875', '2026-10-24 16:30:23.326875'),
(233, 4, 13, '2027-10-24', 300.00, 1, '2027-11-03', '2026-10-24 16:30:23.328902', '2026-10-24 16:30:23.328902'),
(234, 4, 14, '2027-11-24', 300.00, 1, '2027-12-04', '2026-10-24 16:30:23.330987', '2026-10-24 16:30:23.330987'),
(235, 4, 15, '2027-12-24', 300.00, 1, '2028-01-03', '2026-10-24 16:30:23.333579', '2026-10-24 16:30:23.333579'),
(236, 4, 16, '2028-01-24', 300.00, 1, '2028-02-03', '2026-10-24 16:30:23.336051', '2026-10-24 16:30:23.336051'),
(237, 4, 17, '2028-02-24', 300.00, 1, '2028-03-05', '2026-10-24 16:30:23.337932', '2026-10-24 16:30:23.337932'),
(238, 4, 18, '2028-03-24', 300.00, 1, '2028-04-03', '2026-10-24 16:30:23.339871', '2026-10-24 16:30:23.339871'),
(239, 4, 19, '2028-04-24', 300.00, 1, '2028-05-04', '2026-10-24 16:30:23.342242', '2026-10-24 16:30:23.342242'),
(240, 4, 20, '2028-05-24', 300.00, 1, '2028-06-03', '2026-10-24 16:30:23.343847', '2026-10-24 16:30:23.343847'),
(241, 4, 21, '2028-06-24', 300.00, 1, '2028-07-04', '2026-10-24 16:30:23.345400', '2026-10-24 16:30:23.345400'),
(242, 4, 22, '2028-07-24', 300.00, 1, '2028-08-03', '2026-10-24 16:30:23.347966', '2026-10-24 16:30:23.347966'),
(243, 4, 23, '2028-08-24', 300.00, 1, '2028-09-03', '2026-10-24 16:30:23.350347', '2026-10-24 16:30:23.350347'),
(244, 4, 24, '2028-09-24', 300.00, 1, '2028-10-04', '2026-10-24 16:30:23.351896', '2026-10-24 16:30:23.351896'),
(245, 4, 25, '2028-10-24', 300.00, 1, '2028-11-03', '2026-10-24 16:30:23.353187', '2026-10-24 16:30:23.353187'),
(246, 4, 26, '2028-11-24', 300.00, 1, '2028-12-04', '2026-10-24 16:30:23.354542', '2026-10-24 16:30:23.354542'),
(247, 4, 27, '2028-12-24', 300.00, 1, '2029-01-03', '2026-10-24 16:30:23.355836', '2026-10-24 16:30:23.355836'),
(248, 4, 28, '2029-01-24', 300.00, 1, '2029-02-03', '2026-10-24 16:30:23.357376', '2026-10-24 16:30:23.357376'),
(249, 4, 29, '2029-02-24', 300.00, 1, '2029-03-06', '2026-10-24 16:30:23.359055', '2026-10-24 16:30:23.359055'),
(250, 4, 30, '2029-03-24', 300.00, 1, '2029-04-03', '2026-10-24 16:30:23.361932', '2026-10-24 16:30:23.361932'),
(251, 4, 31, '2029-04-24', 300.00, 1, '2029-05-04', '2026-10-24 16:30:23.363525', '2026-10-24 16:30:23.363525'),
(252, 4, 32, '2029-05-24', 300.00, 1, '2029-06-03', '2026-10-24 16:30:23.365289', '2026-10-24 16:30:23.365289'),
(253, 4, 33, '2029-06-24', 300.00, 1, '2029-07-04', '2026-10-24 16:30:23.367153', '2026-10-24 16:30:23.367153'),
(254, 4, 34, '2029-07-24', 300.00, 1, '2029-08-03', '2026-10-24 16:30:23.368807', '2026-10-24 16:30:23.368807'),
(255, 4, 35, '2029-08-24', 300.00, 1, '2029-09-03', '2026-10-24 16:30:23.370311', '2026-10-24 16:30:23.370311'),
(256, 4, 36, '2029-09-24', 300.00, 1, '2029-10-04', '2026-10-24 16:30:23.371751', '2026-10-24 16:30:23.371751'),
(257, 4, 37, '2029-10-24', 300.00, 1, '2029-11-03', '2026-10-24 16:30:23.373192', '2026-10-24 16:30:23.373192'),
(258, 4, 38, '2029-11-24', 300.00, 1, '2029-12-04', '2026-10-24 16:30:23.374979', '2026-10-24 16:30:23.374979'),
(259, 4, 39, '2029-12-24', 300.00, 1, '2030-01-03', '2026-10-24 16:30:23.377372', '2026-10-24 16:30:23.377372'),
(260, 4, 40, '2030-01-24', 300.00, 1, '2030-02-03', '2026-10-24 16:30:23.379140', '2026-10-24 16:30:23.379140'),
(261, 4, 41, '2030-02-24', 300.00, 1, '2030-03-06', '2026-10-24 16:30:23.380885', '2026-10-24 16:30:23.380885'),
(262, 4, 42, '2030-03-24', 300.00, 1, '2030-04-03', '2026-10-24 16:30:23.383466', '2026-10-24 16:30:23.383466'),
(263, 4, 43, '2030-04-24', 300.00, 1, '2030-05-04', '2026-10-24 16:30:23.385355', '2026-10-24 16:30:23.385355'),
(264, 4, 44, '2030-05-24', 300.00, 1, '2030-06-03', '2026-10-24 16:30:23.387246', '2026-10-24 16:30:23.387246'),
(265, 4, 45, '2030-06-24', 300.00, 1, '2030-07-04', '2026-10-24 16:30:23.389240', '2026-10-24 16:30:23.389240'),
(266, 4, 46, '2030-07-24', 300.00, 1, '2030-08-03', '2026-10-24 16:30:23.392815', '2026-10-24 16:30:23.392815'),
(267, 4, 47, '2030-08-24', 300.00, 1, '2030-09-03', '2026-10-24 16:30:23.394976', '2026-10-24 16:30:23.394976'),
(268, 4, 48, '2030-09-24', 300.00, 1, '2030-10-04', '2026-10-24 16:30:23.396975', '2026-10-24 16:30:23.396975'),
(269, 4, 49, '2030-10-24', 300.00, 1, '2030-11-03', '2026-10-24 16:30:23.398803', '2026-10-24 16:30:23.398803'),
(270, 4, 50, '2030-11-24', 300.00, 1, '2030-12-04', '2026-10-24 16:30:23.400765', '2026-10-24 16:30:23.400765'),
(271, 4, 51, '2030-12-24', 300.00, 1, '2031-01-03', '2026-10-24 16:30:23.402064', '2026-10-24 16:30:23.402064'),
(272, 4, 52, '2031-01-24', 300.00, 1, '2031-02-03', '2026-10-24 16:30:23.403496', '2026-10-24 16:30:23.403496'),
(273, 4, 53, '2031-02-24', 300.00, 1, '2031-03-06', '2026-10-24 16:30:23.404956', '2026-10-24 16:30:23.404956'),
(274, 4, 54, '2031-03-24', 300.00, 1, '2031-04-03', '2026-10-24 16:30:23.406858', '2026-10-24 16:30:23.406858'),
(275, 4, 55, '2031-04-24', 300.00, 1, '2031-05-04', '2026-10-24 16:30:23.408248', '2026-10-24 16:30:23.408248'),
(276, 4, 56, '2031-05-24', 300.00, 1, '2031-06-03', '2026-10-24 16:30:23.409854', '2026-10-24 16:30:23.409854'),
(277, 4, 57, '2031-06-24', 300.00, 1, '2031-07-04', '2026-10-24 16:30:23.411328', '2026-10-24 16:30:23.411328'),
(278, 4, 58, '2031-07-24', 300.00, 1, '2031-08-03', '2026-10-24 16:30:23.412638', '2026-10-24 16:30:23.412638'),
(279, 4, 59, '2031-08-24', 300.00, 1, '2031-09-03', '2026-10-24 16:30:23.413909', '2026-10-24 16:30:23.413909'),
(280, 4, 60, '2031-09-24', 300.00, 1, '2031-10-04', '2026-10-24 16:30:23.415299', '2026-10-24 16:30:23.415299'),
(281, 5, 1, '2026-10-24', 2500.00, 1, '2026-11-03', '2026-10-24 16:44:57.206646', '2026-10-24 16:44:57.206646'),
(282, 6, 1, '2026-10-24', 2500.00, 1, '2026-11-03', '2026-10-24 17:04:04.172485', '2026-10-24 17:04:04.172485'),
(283, 7, 1, '2026-10-24', 208.33, 1, '2026-11-03', '2026-10-24 17:13:40.047564', '2026-10-24 17:13:40.047564'),
(284, 7, 2, '2026-11-24', 208.33, 1, '2026-12-04', '2026-10-24 17:13:40.052813', '2026-10-24 17:13:40.052813'),
(285, 7, 3, '2026-12-24', 208.33, 1, '2027-01-03', '2026-10-24 17:13:40.055208', '2026-10-24 17:13:40.055208'),
(286, 7, 4, '2027-01-24', 208.33, 1, '2027-02-03', '2026-10-24 17:13:40.057582', '2026-10-24 17:13:40.057582'),
(287, 7, 5, '2027-02-24', 208.33, 1, '2027-03-06', '2026-10-24 17:13:40.059890', '2026-10-24 17:13:40.059890'),
(288, 7, 6, '2027-03-24', 208.33, 1, '2027-04-03', '2026-10-24 17:13:40.064086', '2026-10-24 17:13:40.064086'),
(289, 7, 7, '2027-04-24', 208.33, 1, '2027-05-04', '2026-10-24 17:13:40.067475', '2026-10-24 17:13:40.067475'),
(290, 7, 8, '2027-05-24', 208.33, 1, '2027-06-03', '2026-10-24 17:13:40.070155', '2026-10-24 17:13:40.070155'),
(291, 7, 9, '2027-06-24', 208.33, 1, '2027-07-04', '2026-10-24 17:13:40.072522', '2026-10-24 17:13:40.072522'),
(292, 7, 10, '2027-07-24', 208.33, 1, '2027-08-03', '2026-10-24 17:13:40.074995', '2026-10-24 17:13:40.074995'),
(293, 7, 11, '2027-08-24', 208.33, 1, '2027-09-03', '2026-10-24 17:13:40.079574', '2026-10-24 17:13:40.079574'),
(294, 7, 12, '2027-09-24', 208.33, 1, '2027-10-04', '2026-10-24 17:13:40.082164', '2026-10-24 17:13:40.082164'),
(295, 8, 1, '2026-10-24', 50.00, 1, '2026-11-03', '2026-10-24 17:42:56.654331', '2026-10-24 17:42:56.654331'),
(296, 8, 2, '2026-11-08', 50.00, 1, '2026-11-18', '2026-10-24 17:42:56.665759', '2026-10-24 17:42:56.665759'),
(297, 8, 3, '2026-11-23', 50.00, 1, '2026-12-03', '2026-10-24 17:42:56.667920', '2026-10-24 17:42:56.667920'),
(298, 8, 4, '2026-12-08', 50.00, 1, '2026-12-18', '2026-10-24 17:42:56.669772', '2026-10-24 17:42:56.669772'),
(299, 8, 5, '2026-12-23', 50.00, 1, '2027-01-02', '2026-10-24 17:42:56.671899', '2026-10-24 17:42:56.671899'),
(300, 8, 6, '2027-01-07', 50.00, 1, '2027-01-17', '2026-10-24 17:42:56.674261', '2026-10-24 17:42:56.674261');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(301, 8, 7, '2027-01-22', 50.00, 1, '2027-02-01', '2026-10-24 17:42:56.676191', '2026-10-24 17:42:56.676191'),
(302, 8, 8, '2027-02-06', 50.00, 1, '2027-02-16', '2026-10-24 17:42:56.677856', '2026-10-24 17:42:56.677856'),
(303, 8, 9, '2027-02-21', 50.00, 1, '2027-03-03', '2026-10-24 17:42:56.679485', '2026-10-24 17:42:56.679485'),
(304, 8, 10, '2027-03-08', 50.00, 1, '2027-03-18', '2026-10-24 17:42:56.681193', '2026-10-24 17:42:56.681193'),
(305, 8, 11, '2027-03-23', 50.00, 1, '2027-04-02', '2026-10-24 17:42:56.682954', '2026-10-24 17:42:56.682954'),
(306, 8, 12, '2027-04-07', 50.00, 1, '2027-04-17', '2026-10-24 17:42:56.684868', '2026-10-24 17:42:56.684868'),
(307, 8, 13, '2027-04-22', 50.00, 1, '2027-05-02', '2026-10-24 17:42:56.686558', '2026-10-24 17:42:56.686558'),
(308, 8, 14, '2027-05-07', 50.00, 1, '2027-05-17', '2026-10-24 17:42:56.688367', '2026-10-24 17:42:56.688367'),
(309, 8, 15, '2027-05-22', 50.00, 1, '2027-06-01', '2026-10-24 17:42:56.691045', '2026-10-24 17:42:56.691045'),
(310, 8, 16, '2027-06-06', 50.00, 1, '2027-06-16', '2026-10-24 17:42:56.692525', '2026-10-24 17:42:56.692525'),
(311, 8, 17, '2027-06-21', 50.00, 1, '2027-07-01', '2026-10-24 17:42:56.693987', '2026-10-24 17:42:56.693987'),
(312, 8, 18, '2027-07-06', 50.00, 1, '2027-07-16', '2026-10-24 17:42:56.695348', '2026-10-24 17:42:56.695348'),
(313, 8, 19, '2027-07-21', 50.00, 1, '2027-07-31', '2026-10-24 17:42:56.696957', '2026-10-24 17:42:56.696957'),
(314, 8, 20, '2027-08-05', 50.00, 1, '2027-08-15', '2026-10-24 17:42:56.698958', '2026-10-24 17:42:56.698958'),
(315, 8, 21, '2027-08-20', 50.00, 1, '2027-08-30', '2026-10-24 17:42:56.700632', '2026-10-24 17:42:56.700632'),
(316, 8, 22, '2027-09-04', 50.00, 1, '2027-09-14', '2026-10-24 17:42:56.702230', '2026-10-24 17:42:56.702230'),
(317, 8, 23, '2027-09-19', 50.00, 1, '2027-09-29', '2026-10-24 17:42:56.703695', '2026-10-24 17:42:56.703695'),
(318, 8, 24, '2027-10-04', 50.00, 1, '2027-10-14', '2026-10-24 17:42:56.705527', '2026-10-24 17:42:56.705527'),
(399, 10, 1, '2026-10-29', 30.42, 1, '2026-11-08', '2026-10-30 00:05:37.543217', '2026-10-30 00:05:37.543217'),
(400, 10, 2, '2026-11-29', 30.42, 1, '2026-12-09', '2026-10-30 00:05:37.548435', '2026-10-30 00:05:37.548435'),
(401, 10, 3, '2026-12-29', 30.42, 1, '2027-01-08', '2026-10-30 00:05:37.550278', '2026-10-30 00:05:37.550278'),
(402, 10, 4, '2027-01-29', 30.42, 1, '2027-02-08', '2026-10-30 00:05:37.553336', '2026-10-30 00:05:37.553336'),
(403, 10, 5, '2027-02-28', 30.42, 1, '2027-03-10', '2026-10-30 00:05:37.555599', '2026-10-30 00:05:37.555599'),
(404, 10, 6, '2027-03-29', 30.42, 1, '2027-04-08', '2026-10-30 00:05:37.557358', '2026-10-30 00:05:37.557358'),
(405, 10, 7, '2027-04-29', 30.42, 1, '2027-05-09', '2026-10-30 00:05:37.559241', '2026-10-30 00:05:37.559241'),
(406, 10, 8, '2027-05-29', 30.42, 1, '2027-06-08', '2026-10-30 00:05:37.560876', '2026-10-30 00:05:37.560876'),
(407, 10, 9, '2027-06-29', 30.42, 1, '2027-07-09', '2026-10-30 00:05:37.562316', '2026-10-30 00:05:37.562316'),
(408, 10, 10, '2027-07-29', 30.42, 1, '2027-08-08', '2026-10-30 00:05:37.563906', '2026-10-30 00:05:37.563906'),
(409, 10, 11, '2027-08-29', 30.42, 1, '2027-09-08', '2026-10-30 00:05:37.567764', '2026-10-30 00:05:37.567764'),
(410, 10, 12, '2027-09-29', 30.38, 1, '2027-10-09', '2026-10-30 00:05:37.569387', '2026-10-30 00:05:37.569387'),
(411, 11, 1, '2026-12-10', 30.42, 1, '2026-12-20', '2026-12-10 22:41:21.735974', '2026-12-10 22:41:21.735974'),
(412, 11, 2, '2027-01-10', 30.42, 1, '2027-01-20', '2026-12-10 22:41:21.744606', '2026-12-10 22:41:21.744606'),
(413, 11, 3, '2027-02-10', 30.42, 1, '2027-02-20', '2026-12-10 22:41:21.747134', '2026-12-10 22:41:21.747134'),
(414, 11, 4, '2027-03-10', 30.42, 1, '2027-03-20', '2026-12-10 22:41:21.749360', '2026-12-10 22:41:21.749360'),
(415, 11, 5, '2027-04-10', 30.42, 1, '2027-04-20', '2026-12-10 22:41:21.752156', '2026-12-10 22:41:21.752156'),
(416, 11, 6, '2027-05-10', 30.42, 1, '2027-05-20', '2026-12-10 22:41:21.755945', '2026-12-10 22:41:21.755945'),
(417, 11, 7, '2027-06-10', 30.42, 1, '2027-06-20', '2026-12-10 22:41:21.758005', '2026-12-10 22:41:21.758005'),
(418, 11, 8, '2027-07-10', 30.42, 1, '2027-07-20', '2026-12-10 22:41:21.759774', '2026-12-10 22:41:21.759774'),
(419, 11, 9, '2027-08-10', 30.42, 1, '2027-08-20', '2026-12-10 22:41:21.762246', '2026-12-10 22:41:21.762246'),
(420, 11, 10, '2027-09-10', 30.42, 1, '2027-09-20', '2026-12-10 22:41:21.764201', '2026-12-10 22:41:21.764201'),
(421, 11, 11, '2027-10-10', 30.42, 1, '2027-10-20', '2026-12-10 22:41:21.766083', '2026-12-10 22:41:21.766083'),
(422, 11, 12, '2027-11-10', 30.38, 1, '2027-11-20', '2026-12-10 22:41:21.768848', '2026-12-10 22:41:21.768848'),
(423, 12, 1, '2026-12-17', 208.33, 1, '2026-12-27', '2026-12-17 19:57:26.140749', '2026-12-17 19:57:26.140749'),
(424, 12, 2, '2027-01-17', 208.33, 1, '2027-01-27', '2026-12-17 19:57:26.146222', '2026-12-17 19:57:26.146222'),
(425, 12, 3, '2027-02-17', 208.33, 1, '2027-02-27', '2026-12-17 19:57:26.149361', '2026-12-17 19:57:26.149361'),
(426, 12, 4, '2027-03-17', 208.33, 1, '2027-03-27', '2026-12-17 19:57:26.152618', '2026-12-17 19:57:26.152618'),
(427, 12, 5, '2027-04-17', 208.33, 1, '2027-04-27', '2026-12-17 19:57:26.155764', '2026-12-17 19:57:26.155764'),
(428, 12, 6, '2027-05-17', 208.33, 1, '2027-05-27', '2026-12-17 19:57:26.160765', '2026-12-17 19:57:26.160765'),
(429, 12, 7, '2027-06-17', 208.33, 1, '2027-06-27', '2026-12-17 19:57:26.163574', '2026-12-17 19:57:26.163574'),
(430, 12, 8, '2027-07-17', 208.33, 1, '2027-07-27', '2026-12-17 19:57:26.167085', '2026-12-17 19:57:26.167085'),
(431, 12, 9, '2027-08-17', 208.33, 1, '2027-08-27', '2026-12-17 19:57:26.169507', '2026-12-17 19:57:26.169507'),
(432, 12, 10, '2027-09-17', 208.33, 1, '2027-09-27', '2026-12-17 19:57:26.171757', '2026-12-17 19:57:26.171757'),
(433, 12, 11, '2027-10-17', 208.33, 1, '2027-10-27', '2026-12-17 19:57:26.174116', '2026-12-17 19:57:26.174116'),
(434, 12, 12, '2027-11-17', 208.33, 1, '2027-11-27', '2026-12-17 19:57:26.177320', '2026-12-17 19:57:26.177320'),
(435, 13, 1, '2026-12-17', 208.33, 1, '2026-12-27', '2026-12-17 20:13:08.514051', '2026-12-17 20:13:08.514051'),
(436, 13, 2, '2027-01-17', 208.33, 1, '2027-01-27', '2026-12-17 20:13:08.519018', '2026-12-17 20:13:08.519018'),
(437, 13, 3, '2027-02-17', 208.33, 1, '2027-02-27', '2026-12-17 20:13:08.521620', '2026-12-17 20:13:08.521620'),
(438, 13, 4, '2027-03-17', 208.33, 1, '2027-03-27', '2026-12-17 20:13:08.524523', '2026-12-17 20:13:08.524523'),
(439, 13, 5, '2027-04-17', 208.33, 1, '2027-04-27', '2026-12-17 20:13:08.527037', '2026-12-17 20:13:08.527037'),
(440, 13, 6, '2027-05-17', 208.33, 1, '2027-05-27', '2026-12-17 20:13:08.530230', '2026-12-17 20:13:08.530230'),
(441, 13, 7, '2027-06-17', 208.33, 1, '2027-06-27', '2026-12-17 20:13:08.532489', '2026-12-17 20:13:08.532489'),
(442, 13, 8, '2027-07-17', 208.33, 1, '2027-07-27', '2026-12-17 20:13:08.541861', '2026-12-17 20:13:08.541861'),
(443, 13, 9, '2027-08-17', 208.33, 1, '2027-08-27', '2026-12-17 20:13:08.544814', '2026-12-17 20:13:08.544814'),
(444, 13, 10, '2027-09-17', 208.33, 1, '2027-09-27', '2026-12-17 20:13:08.547429', '2026-12-17 20:13:08.547429'),
(445, 13, 11, '2027-10-17', 208.33, 1, '2027-10-27', '2026-12-17 20:13:08.550371', '2026-12-17 20:13:08.550371'),
(446, 13, 12, '2027-11-17', 208.33, 1, '2027-11-27', '2026-12-17 20:13:08.553496', '2026-12-17 20:13:08.553496'),
(447, 14, 1, '2026-12-17', 300.00, 1, '2026-12-27', '2026-12-17 22:26:43.193335', '2026-12-17 22:26:43.193335'),
(448, 14, 2, '2027-01-17', 300.00, 1, '2027-01-27', '2026-12-17 22:26:43.201684', '2026-12-17 22:26:43.201684'),
(449, 14, 3, '2027-02-17', 300.00, 1, '2027-02-27', '2026-12-17 22:26:43.204524', '2026-12-17 22:26:43.204524'),
(450, 14, 4, '2027-03-17', 300.00, 1, '2027-03-27', '2026-12-17 22:26:43.206672', '2026-12-17 22:26:43.206672'),
(451, 14, 5, '2027-04-17', 300.00, 1, '2027-04-27', '2026-12-17 22:26:43.208607', '2026-12-17 22:26:43.208607'),
(452, 14, 6, '2027-05-17', 300.00, 1, '2027-05-27', '2026-12-17 22:26:43.211812', '2026-12-17 22:26:43.211812'),
(453, 14, 7, '2027-06-17', 300.00, 1, '2027-06-27', '2026-12-17 22:26:43.214196', '2026-12-17 22:26:43.214196'),
(454, 14, 8, '2027-07-17', 300.00, 1, '2027-07-27', '2026-12-17 22:26:43.216031', '2026-12-17 22:26:43.216031'),
(455, 14, 9, '2027-08-17', 300.00, 1, '2027-08-27', '2026-12-17 22:26:43.217901', '2026-12-17 22:26:43.217901'),
(456, 14, 10, '2027-09-17', 300.00, 1, '2027-09-27', '2026-12-17 22:26:43.219923', '2026-12-17 22:26:43.219923'),
(457, 14, 11, '2027-10-17', 300.00, 1, '2027-10-27', '2026-12-17 22:26:43.221800', '2026-12-17 22:26:43.221800'),
(458, 14, 12, '2027-11-17', 300.00, 1, '2027-11-27', '2026-12-17 22:26:43.223491', '2026-12-17 22:26:43.223491'),
(459, 14, 13, '2027-12-17', 300.00, 1, '2027-12-27', '2026-12-17 22:26:43.225226', '2026-12-17 22:26:43.225226'),
(460, 14, 14, '2028-01-17', 300.00, 1, '2028-01-27', '2026-12-17 22:26:43.226980', '2026-12-17 22:26:43.226980'),
(461, 14, 15, '2028-02-17', 300.00, 1, '2028-02-27', '2026-12-17 22:26:43.228664', '2026-12-17 22:26:43.228664'),
(462, 14, 16, '2028-03-17', 300.00, 1, '2028-03-27', '2026-12-17 22:26:43.230725', '2026-12-17 22:26:43.230725'),
(463, 14, 17, '2028-04-17', 300.00, 1, '2028-04-27', '2026-12-17 22:26:43.232201', '2026-12-17 22:26:43.232201'),
(464, 14, 18, '2028-05-17', 300.00, 1, '2028-05-27', '2026-12-17 22:26:43.233919', '2026-12-17 22:26:43.233919'),
(465, 14, 19, '2028-06-17', 300.00, 1, '2028-06-27', '2026-12-17 22:26:43.235487', '2026-12-17 22:26:43.235487'),
(466, 14, 20, '2028-07-17', 300.00, 1, '2028-07-27', '2026-12-17 22:26:43.237465', '2026-12-17 22:26:43.237465'),
(467, 14, 21, '2028-08-17', 300.00, 1, '2028-08-27', '2026-12-17 22:26:43.239101', '2026-12-17 22:26:43.239101'),
(468, 14, 22, '2028-09-17', 300.00, 1, '2028-09-27', '2026-12-17 22:26:43.240667', '2026-12-17 22:26:43.240667'),
(469, 14, 23, '2028-10-17', 300.00, 1, '2028-10-27', '2026-12-17 22:26:43.242162', '2026-12-17 22:26:43.242162'),
(470, 14, 24, '2028-11-17', 300.00, 1, '2028-11-27', '2026-12-17 22:26:43.243728', '2026-12-17 22:26:43.243728'),
(471, 14, 25, '2028-12-17', 300.00, 1, '2028-12-27', '2026-12-17 22:26:43.251430', '2026-12-17 22:26:43.251430'),
(472, 14, 26, '2029-01-17', 300.00, 1, '2029-01-27', '2026-12-17 22:26:43.253779', '2026-12-17 22:26:43.253779'),
(473, 14, 27, '2029-02-17', 300.00, 1, '2029-02-27', '2026-12-17 22:26:43.255343', '2026-12-17 22:26:43.255343'),
(474, 14, 28, '2029-03-17', 300.00, 1, '2029-03-27', '2026-12-17 22:26:43.257225', '2026-12-17 22:26:43.257225'),
(475, 14, 29, '2029-04-17', 300.00, 1, '2029-04-27', '2026-12-17 22:26:43.259032', '2026-12-17 22:26:43.259032'),
(476, 14, 30, '2029-05-17', 300.00, 1, '2029-05-27', '2026-12-17 22:26:43.260791', '2026-12-17 22:26:43.260791'),
(477, 14, 31, '2029-06-17', 300.00, 1, '2029-06-27', '2026-12-17 22:26:43.262606', '2026-12-17 22:26:43.262606'),
(478, 14, 32, '2029-07-17', 300.00, 1, '2029-07-27', '2026-12-17 22:26:43.264767', '2026-12-17 22:26:43.264767'),
(479, 14, 33, '2029-08-17', 300.00, 1, '2029-08-27', '2026-12-17 22:26:43.266242', '2026-12-17 22:26:43.266242'),
(480, 14, 34, '2029-09-17', 300.00, 1, '2029-09-27', '2026-12-17 22:26:43.267795', '2026-12-17 22:26:43.267795');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(481, 14, 35, '2029-10-17', 300.00, 1, '2029-10-27', '2026-12-17 22:26:43.269561', '2026-12-17 22:26:43.269561'),
(482, 14, 36, '2029-11-17', 300.00, 1, '2029-11-27', '2026-12-17 22:26:43.271277', '2026-12-17 22:26:43.271277'),
(483, 14, 37, '2029-12-17', 300.00, 1, '2029-12-27', '2026-12-17 22:26:43.272719', '2026-12-17 22:26:43.272719'),
(484, 14, 38, '2030-01-17', 300.00, 1, '2030-01-27', '2026-12-17 22:26:43.274284', '2026-12-17 22:26:43.274284'),
(485, 14, 39, '2030-02-17', 300.00, 1, '2030-02-27', '2026-12-17 22:26:43.275940', '2026-12-17 22:26:43.275940'),
(486, 14, 40, '2030-03-17', 300.00, 1, '2030-03-27', '2026-12-17 22:26:43.277365', '2026-12-17 22:26:43.277365'),
(487, 14, 41, '2030-04-17', 300.00, 1, '2030-04-27', '2026-12-17 22:26:43.278797', '2026-12-17 22:26:43.278797'),
(488, 14, 42, '2030-05-17', 300.00, 1, '2030-05-27', '2026-12-17 22:26:43.280779', '2026-12-17 22:26:43.280779'),
(489, 14, 43, '2030-06-17', 300.00, 1, '2030-06-27', '2026-12-17 22:26:43.282582', '2026-12-17 22:26:43.282582'),
(490, 14, 44, '2030-07-17', 300.00, 1, '2030-07-27', '2026-12-17 22:26:43.284309', '2026-12-17 22:26:43.284309'),
(491, 14, 45, '2030-08-17', 300.00, 1, '2030-08-27', '2026-12-17 22:26:43.286205', '2026-12-17 22:26:43.286205'),
(492, 14, 46, '2030-09-17', 300.00, 1, '2030-09-27', '2026-12-17 22:26:43.288266', '2026-12-17 22:26:43.288266'),
(493, 14, 47, '2030-10-17', 300.00, 1, '2030-10-27', '2026-12-17 22:26:43.289705', '2026-12-17 22:26:43.289705'),
(494, 14, 48, '2030-11-17', 300.00, 1, '2030-11-27', '2026-12-17 22:26:43.291289', '2026-12-17 22:26:43.291289'),
(495, 14, 49, '2030-12-17', 300.00, 1, '2030-12-27', '2026-12-17 22:26:43.292929', '2026-12-17 22:26:43.292929'),
(496, 14, 50, '2031-01-17', 300.00, 1, '2031-01-27', '2026-12-17 22:26:43.294398', '2026-12-17 22:26:43.294398'),
(497, 14, 51, '2031-02-17', 300.00, 1, '2031-02-27', '2026-12-17 22:26:43.295970', '2026-12-17 22:26:43.295970'),
(498, 14, 52, '2031-03-17', 300.00, 1, '2031-03-27', '2026-12-17 22:26:43.298104', '2026-12-17 22:26:43.298104'),
(499, 14, 53, '2031-04-17', 300.00, 1, '2031-04-27', '2026-12-17 22:26:43.299795', '2026-12-17 22:26:43.299795'),
(500, 14, 54, '2031-05-17', 300.00, 1, '2031-05-27', '2026-12-17 22:26:43.301299', '2026-12-17 22:26:43.301299'),
(501, 14, 55, '2031-06-17', 300.00, 1, '2031-06-27', '2026-12-17 22:26:43.303013', '2026-12-17 22:26:43.303013'),
(502, 14, 56, '2031-07-17', 300.00, 1, '2031-07-27', '2026-12-17 22:26:43.304623', '2026-12-17 22:26:43.304623'),
(503, 14, 57, '2031-08-17', 300.00, 1, '2031-08-27', '2026-12-17 22:26:43.306079', '2026-12-17 22:26:43.306079'),
(504, 14, 58, '2031-09-17', 300.00, 1, '2031-09-27', '2026-12-17 22:26:43.307408', '2026-12-17 22:26:43.307408'),
(505, 14, 59, '2031-10-17', 300.00, 1, '2031-10-27', '2026-12-17 22:26:43.308727', '2026-12-17 22:26:43.308727'),
(506, 14, 60, '2031-11-17', 300.00, 1, '2031-11-27', '2026-12-17 22:26:43.310108', '2026-12-17 22:26:43.310108'),
(519, 23, 1, '2026-12-23', 1200.00, 1, '2027-01-02', '2026-12-23 22:52:23.387016', '2026-12-23 22:52:23.387016'),
(520, 24, 1, '2026-12-23', 25.00, 1, '2027-01-02', '2026-12-23 23:19:55.911568', '2026-12-23 23:19:55.911568'),
(521, 24, 2, '2026-12-30', 25.00, 1, '2027-01-09', '2026-12-23 23:19:55.918916', '2026-12-23 23:19:55.918916'),
(522, 24, 3, '2027-01-06', 25.00, 1, '2027-01-16', '2026-12-23 23:19:55.921476', '2026-12-23 23:19:55.921476'),
(523, 24, 4, '2027-01-13', 25.00, 1, '2027-01-23', '2026-12-23 23:19:55.923981', '2026-12-23 23:19:55.923981'),
(524, 24, 5, '2027-01-20', 25.00, 1, '2027-01-30', '2026-12-23 23:19:55.926497', '2026-12-23 23:19:55.926497'),
(525, 24, 6, '2027-01-27', 25.00, 1, '2027-02-06', '2026-12-23 23:19:55.930559', '2026-12-23 23:19:55.930559'),
(526, 24, 7, '2027-02-03', 25.00, 1, '2027-02-13', '2026-12-23 23:19:55.933396', '2026-12-23 23:19:55.933396'),
(527, 24, 8, '2027-02-10', 25.00, 1, '2027-02-20', '2026-12-23 23:19:55.935502', '2026-12-23 23:19:55.935502'),
(528, 24, 9, '2027-02-17', 25.00, 1, '2027-02-27', '2026-12-23 23:19:55.937713', '2026-12-23 23:19:55.937713'),
(529, 24, 10, '2027-02-24', 25.00, 1, '2027-03-06', '2026-12-23 23:19:55.939976', '2026-12-23 23:19:55.939976'),
(530, 24, 11, '2027-03-03', 25.00, 1, '2027-03-13', '2026-12-23 23:19:55.943877', '2026-12-23 23:19:55.943877'),
(531, 24, 12, '2027-03-10', 25.00, 1, '2027-03-20', '2026-12-23 23:19:55.946225', '2026-12-23 23:19:55.946225'),
(532, 24, 13, '2027-03-17', 25.00, 1, '2027-03-27', '2026-12-23 23:19:55.948154', '2026-12-23 23:19:55.948154'),
(533, 24, 14, '2027-03-24', 25.00, 1, '2027-04-03', '2026-12-23 23:19:55.950091', '2026-12-23 23:19:55.950091'),
(534, 24, 15, '2027-03-31', 25.00, 1, '2027-04-10', '2026-12-23 23:19:55.952053', '2026-12-23 23:19:55.952053'),
(535, 24, 16, '2027-04-07', 25.00, 1, '2027-04-17', '2026-12-23 23:19:55.953927', '2026-12-23 23:19:55.953927'),
(536, 24, 17, '2027-04-14', 25.00, 1, '2027-04-24', '2026-12-23 23:19:55.955782', '2026-12-23 23:19:55.955782'),
(537, 24, 18, '2027-04-21', 25.00, 1, '2027-05-01', '2026-12-23 23:19:55.957436', '2026-12-23 23:19:55.957436'),
(538, 24, 19, '2027-04-28', 25.00, 1, '2027-05-08', '2026-12-23 23:19:55.959169', '2026-12-23 23:19:55.959169'),
(539, 24, 20, '2027-05-05', 25.00, 1, '2027-05-15', '2026-12-23 23:19:55.960875', '2026-12-23 23:19:55.960875'),
(540, 24, 21, '2027-05-12', 25.00, 1, '2027-05-22', '2026-12-23 23:19:55.962833', '2026-12-23 23:19:55.962833'),
(541, 24, 22, '2027-05-19', 25.00, 1, '2027-05-29', '2026-12-23 23:19:55.964344', '2026-12-23 23:19:55.964344'),
(542, 24, 23, '2027-05-26', 25.00, 1, '2027-06-05', '2026-12-23 23:19:55.965840', '2026-12-23 23:19:55.965840'),
(543, 24, 24, '2027-06-02', 25.00, 1, '2027-06-12', '2026-12-23 23:19:55.967328', '2026-12-23 23:19:55.967328'),
(544, 24, 25, '2027-06-09', 25.00, 1, '2027-06-19', '2026-12-23 23:19:55.968827', '2026-12-23 23:19:55.968827'),
(545, 24, 26, '2027-06-16', 25.00, 1, '2027-06-26', '2026-12-23 23:19:55.970366', '2026-12-23 23:19:55.970366'),
(546, 24, 27, '2027-06-23', 25.00, 1, '2027-07-03', '2026-12-23 23:19:55.972342', '2026-12-23 23:19:55.972342'),
(547, 24, 28, '2027-06-30', 25.00, 1, '2027-07-10', '2026-12-23 23:19:55.974600', '2026-12-23 23:19:55.974600'),
(548, 24, 29, '2027-07-07', 25.00, 1, '2027-07-17', '2026-12-23 23:19:55.976934', '2026-12-23 23:19:55.976934'),
(549, 24, 30, '2027-07-14', 25.00, 1, '2027-07-24', '2026-12-23 23:19:55.979885', '2026-12-23 23:19:55.979885'),
(550, 24, 31, '2027-07-21', 25.00, 1, '2027-07-31', '2026-12-23 23:19:55.982294', '2026-12-23 23:19:55.982294'),
(551, 24, 32, '2027-07-28', 25.00, 1, '2027-08-07', '2026-12-23 23:19:55.984278', '2026-12-23 23:19:55.984278'),
(552, 24, 33, '2027-08-04', 25.00, 1, '2027-08-14', '2026-12-23 23:19:55.985961', '2026-12-23 23:19:55.985961'),
(553, 24, 34, '2027-08-11', 25.00, 1, '2027-08-21', '2026-12-23 23:19:55.987581', '2026-12-23 23:19:55.987581'),
(554, 24, 35, '2027-08-18', 25.00, 1, '2027-08-28', '2026-12-23 23:19:55.991638', '2026-12-23 23:19:55.991638'),
(555, 24, 36, '2027-08-25', 25.00, 1, '2027-09-04', '2026-12-23 23:19:55.993283', '2026-12-23 23:19:55.993283'),
(556, 24, 37, '2027-09-01', 25.00, 1, '2027-09-11', '2026-12-23 23:19:55.995148', '2026-12-23 23:19:55.995148'),
(557, 24, 38, '2027-09-08', 25.00, 1, '2027-09-18', '2026-12-23 23:19:55.996751', '2026-12-23 23:19:55.996751'),
(558, 24, 39, '2027-09-15', 25.00, 1, '2027-09-25', '2026-12-23 23:19:55.998458', '2026-12-23 23:19:55.998458'),
(559, 24, 40, '2027-09-22', 25.00, 1, '2027-10-02', '2026-12-23 23:19:56.000265', '2026-12-23 23:19:56.000265'),
(560, 24, 41, '2027-09-29', 25.00, 1, '2027-10-09', '2026-12-23 23:19:56.001972', '2026-12-23 23:19:56.001972'),
(561, 24, 42, '2027-10-06', 25.00, 1, '2027-10-16', '2026-12-23 23:19:56.003653', '2026-12-23 23:19:56.003653'),
(562, 24, 43, '2027-10-13', 25.00, 1, '2027-10-23', '2026-12-23 23:19:56.005808', '2026-12-23 23:19:56.005808'),
(563, 24, 44, '2027-10-20', 25.00, 1, '2027-10-30', '2026-12-23 23:19:56.007352', '2026-12-23 23:19:56.007352'),
(564, 24, 45, '2027-10-27', 25.00, 1, '2027-11-06', '2026-12-23 23:19:56.009071', '2026-12-23 23:19:56.009071'),
(565, 24, 46, '2027-11-03', 25.00, 1, '2027-11-13', '2026-12-23 23:19:56.010867', '2026-12-23 23:19:56.010867'),
(566, 24, 47, '2027-11-10', 25.00, 1, '2027-11-20', '2026-12-23 23:19:56.013159', '2026-12-23 23:19:56.013159'),
(567, 24, 48, '2027-11-17', 25.00, 1, '2027-11-27', '2026-12-23 23:19:56.014836', '2026-12-23 23:19:56.014836'),
(616, 26, 1, '2026-12-23', 275.00, 1, '2027-01-02', '2026-12-23 23:40:56.662000', '2026-12-23 23:40:56.662000'),
(617, 26, 2, '2027-01-23', 275.00, 1, '2027-02-02', '2026-12-23 23:40:56.665800', '2026-12-23 23:40:56.665800'),
(618, 26, 3, '2027-02-23', 275.00, 1, '2027-03-05', '2026-12-23 23:40:56.669253', '2026-12-23 23:40:56.669253'),
(619, 26, 4, '2027-03-23', 275.00, 1, '2027-04-02', '2026-12-23 23:40:56.672387', '2026-12-23 23:40:56.672387'),
(620, 26, 5, '2027-04-23', 275.00, 1, '2027-05-03', '2026-12-23 23:40:56.674344', '2026-12-23 23:40:56.674344'),
(621, 26, 6, '2027-05-23', 275.00, 1, '2027-06-02', '2026-12-23 23:40:56.676882', '2026-12-23 23:40:56.676882'),
(622, 26, 7, '2027-06-23', 275.00, 1, '2027-07-03', '2026-12-23 23:40:56.679025', '2026-12-23 23:40:56.679025'),
(623, 26, 8, '2027-07-23', 275.00, 1, '2027-08-02', '2026-12-23 23:40:56.681229', '2026-12-23 23:40:56.681229'),
(624, 26, 9, '2027-08-23', 275.00, 1, '2027-09-02', '2026-12-23 23:40:56.682835', '2026-12-23 23:40:56.682835'),
(625, 26, 10, '2027-09-23', 275.00, 1, '2027-10-03', '2026-12-23 23:40:56.684849', '2026-12-23 23:40:56.684849'),
(626, 26, 11, '2027-10-23', 275.00, 1, '2027-11-02', '2026-12-23 23:40:56.686568', '2026-12-23 23:40:56.686568'),
(627, 26, 12, '2027-11-23', 275.00, 1, '2027-12-03', '2026-12-23 23:40:56.688580', '2026-12-23 23:40:56.688580'),
(628, 26, 13, '2027-12-23', 275.00, 1, '2028-01-02', '2026-12-23 23:40:56.691062', '2026-12-23 23:40:56.691062'),
(629, 26, 14, '2028-01-23', 275.00, 1, '2028-02-02', '2026-12-23 23:40:56.694246', '2026-12-23 23:40:56.694246'),
(630, 26, 15, '2028-02-23', 275.00, 1, '2028-03-04', '2026-12-23 23:40:56.696086', '2026-12-23 23:40:56.696086'),
(631, 26, 16, '2028-03-23', 275.00, 1, '2028-04-02', '2026-12-23 23:40:56.697562', '2026-12-23 23:40:56.697562'),
(632, 26, 17, '2028-04-23', 275.00, 1, '2028-05-03', '2026-12-23 23:40:56.700214', '2026-12-23 23:40:56.700214'),
(633, 26, 18, '2028-05-23', 275.00, 1, '2028-06-02', '2026-12-23 23:40:56.702083', '2026-12-23 23:40:56.702083'),
(634, 26, 19, '2028-06-23', 275.00, 1, '2028-07-03', '2026-12-23 23:40:56.703940', '2026-12-23 23:40:56.703940'),
(635, 26, 20, '2028-07-23', 275.00, 1, '2028-08-02', '2026-12-23 23:40:56.705826', '2026-12-23 23:40:56.705826'),
(636, 26, 21, '2028-08-23', 275.00, 1, '2028-09-02', '2026-12-23 23:40:56.708113', '2026-12-23 23:40:56.708113'),
(637, 26, 22, '2028-09-23', 275.00, 1, '2028-10-03', '2026-12-23 23:40:56.710393', '2026-12-23 23:40:56.710393'),
(638, 26, 23, '2028-10-23', 275.00, 1, '2028-11-02', '2026-12-23 23:40:56.712258', '2026-12-23 23:40:56.712258'),
(639, 26, 24, '2028-11-23', 275.00, 1, '2028-12-03', '2026-12-23 23:40:56.714504', '2026-12-23 23:40:56.714504'),
(640, 26, 25, '2028-12-23', 275.00, 1, '2029-01-02', '2026-12-23 23:40:56.715991', '2026-12-23 23:40:56.715991');

INSERT INTO cobros_programados (`id`, `contrato_id`, `numero_mensualidad`, `fecha_programada`, `monto`, `estado_id`, `fecha_limite`, `created_at`, `updated_at`) VALUES
(641, 26, 26, '2029-01-23', 275.00, 1, '2029-02-02', '2026-12-23 23:40:56.717290', '2026-12-23 23:40:56.717290'),
(642, 26, 27, '2029-02-23', 275.00, 1, '2029-03-05', '2026-12-23 23:40:56.719782', '2026-12-23 23:40:56.719782'),
(643, 26, 28, '2029-03-23', 275.00, 1, '2029-04-02', '2026-12-23 23:40:56.721648', '2026-12-23 23:40:56.721648'),
(644, 26, 29, '2029-04-23', 275.00, 1, '2029-05-03', '2026-12-23 23:40:56.723738', '2026-12-23 23:40:56.723738'),
(645, 26, 30, '2029-05-23', 275.00, 1, '2029-06-02', '2026-12-23 23:40:56.726138', '2026-12-23 23:40:56.726138'),
(646, 26, 31, '2029-06-23', 275.00, 1, '2029-07-03', '2026-12-23 23:40:56.728140', '2026-12-23 23:40:56.728140'),
(647, 26, 32, '2029-07-23', 275.00, 1, '2029-08-02', '2026-12-23 23:40:56.729618', '2026-12-23 23:40:56.729618'),
(648, 26, 33, '2029-08-23', 275.00, 1, '2029-09-02', '2026-12-23 23:40:56.731097', '2026-12-23 23:40:56.731097'),
(649, 26, 34, '2029-09-23', 275.00, 1, '2029-10-03', '2026-12-23 23:40:56.732497', '2026-12-23 23:40:56.732497'),
(650, 26, 35, '2029-10-23', 275.00, 1, '2029-11-02', '2026-12-23 23:40:56.733919', '2026-12-23 23:40:56.733919'),
(651, 26, 36, '2029-11-23', 275.00, 1, '2029-12-03', '2026-12-23 23:40:56.735490', '2026-12-23 23:40:56.735490'),
(652, 26, 37, '2029-12-23', 275.00, 1, '2030-01-02', '2026-12-23 23:40:56.736856', '2026-12-23 23:40:56.736856'),
(653, 26, 38, '2030-01-23', 275.00, 1, '2030-02-02', '2026-12-23 23:40:56.738855', '2026-12-23 23:40:56.738855'),
(654, 26, 39, '2030-02-23', 275.00, 1, '2030-03-05', '2026-12-23 23:40:56.740425', '2026-12-23 23:40:56.740425'),
(655, 26, 40, '2030-03-23', 275.00, 1, '2030-04-02', '2026-12-23 23:40:56.741898', '2026-12-23 23:40:56.741898'),
(656, 26, 41, '2030-04-23', 275.00, 1, '2030-05-03', '2026-12-23 23:40:56.743660', '2026-12-23 23:40:56.743660'),
(657, 26, 42, '2030-05-23', 275.00, 1, '2030-06-02', '2026-12-23 23:40:56.758021', '2026-12-23 23:40:56.758021'),
(658, 26, 43, '2030-06-23', 275.00, 1, '2030-07-03', '2026-12-23 23:40:56.761005', '2026-12-23 23:40:56.761005'),
(659, 26, 44, '2030-07-23', 275.00, 1, '2030-08-02', '2026-12-23 23:40:56.765422', '2026-12-23 23:40:56.765422'),
(660, 26, 45, '2030-08-23', 275.00, 1, '2030-09-02', '2026-12-23 23:40:56.767114', '2026-12-23 23:40:56.767114'),
(661, 26, 46, '2030-09-23', 275.00, 1, '2030-10-03', '2026-12-23 23:40:56.768571', '2026-12-23 23:40:56.768571'),
(662, 26, 47, '2030-10-23', 275.00, 1, '2030-11-02', '2026-12-23 23:40:56.770199', '2026-12-23 23:40:56.770199'),
(663, 26, 48, '2030-11-23', 275.00, 1, '2030-12-03', '2026-12-23 23:40:56.772556', '2026-12-23 23:40:56.772556'),
(664, 26, 49, '2030-12-23', 275.00, 1, '2031-01-02', '2026-12-23 23:40:56.774212', '2026-12-23 23:40:56.774212'),
(665, 26, 50, '2031-01-23', 275.00, 1, '2031-02-02', '2026-12-23 23:40:56.777099', '2026-12-23 23:40:56.777099'),
(666, 26, 51, '2031-02-23', 275.00, 1, '2031-03-05', '2026-12-23 23:40:56.778962', '2026-12-23 23:40:56.778962'),
(667, 26, 52, '2031-03-23', 275.00, 1, '2031-04-02', '2026-12-23 23:40:56.780395', '2026-12-23 23:40:56.780395'),
(668, 26, 53, '2031-04-23', 275.00, 1, '2031-05-03', '2026-12-23 23:40:56.781975', '2026-12-23 23:40:56.781975'),
(669, 26, 54, '2031-05-23', 275.00, 1, '2031-06-02', '2026-12-23 23:40:56.783314', '2026-12-23 23:40:56.783314'),
(670, 26, 55, '2031-06-23', 275.00, 1, '2031-07-03', '2026-12-23 23:40:56.784545', '2026-12-23 23:40:56.784545'),
(671, 26, 56, '2031-07-23', 275.00, 1, '2031-08-02', '2026-12-23 23:40:56.785848', '2026-12-23 23:40:56.785848'),
(672, 26, 57, '2031-08-23', 275.00, 1, '2031-09-02', '2026-12-23 23:40:56.787774', '2026-12-23 23:40:56.787774'),
(673, 26, 58, '2031-09-23', 275.00, 1, '2031-10-03', '2026-12-23 23:40:56.789766', '2026-12-23 23:40:56.789766'),
(674, 26, 59, '2031-10-23', 275.00, 1, '2031-11-02', '2026-12-23 23:40:56.792094', '2026-12-23 23:40:56.792094'),
(675, 26, 60, '2031-11-23', 275.00, 1, '2031-12-03', '2026-12-23 23:40:56.793740', '2026-12-23 23:40:56.793740'),
(676, 26, 61, '2031-12-23', 275.00, 1, '2032-01-02', '2026-12-23 23:40:56.795515', '2026-12-23 23:40:56.795515'),
(677, 26, 62, '2032-01-23', 275.00, 1, '2032-02-02', '2026-12-23 23:40:56.797184', '2026-12-23 23:40:56.797184'),
(678, 26, 63, '2032-02-23', 275.00, 1, '2032-03-04', '2026-12-23 23:40:56.799563', '2026-12-23 23:40:56.799563'),
(679, 26, 64, '2032-03-23', 275.00, 1, '2032-04-02', '2026-12-23 23:40:56.801812', '2026-12-23 23:40:56.801812'),
(680, 26, 65, '2032-04-23', 275.00, 1, '2032-05-03', '2026-12-23 23:40:56.803305', '2026-12-23 23:40:56.803305'),
(681, 26, 66, '2032-05-23', 275.00, 1, '2032-06-02', '2026-12-23 23:40:56.804824', '2026-12-23 23:40:56.804824'),
(682, 26, 67, '2032-06-23', 275.00, 1, '2032-07-03', '2026-12-23 23:40:56.806264', '2026-12-23 23:40:56.806264'),
(683, 26, 68, '2032-07-23', 275.00, 1, '2032-08-02', '2026-12-23 23:40:56.808843', '2026-12-23 23:40:56.808843'),
(684, 26, 69, '2032-08-23', 275.00, 1, '2032-09-02', '2026-12-23 23:40:56.811136', '2026-12-23 23:40:56.811136'),
(685, 26, 70, '2032-09-23', 275.00, 1, '2032-10-03', '2026-12-23 23:40:56.812406', '2026-12-23 23:40:56.812406'),
(686, 26, 71, '2032-10-23', 275.00, 1, '2032-11-02', '2026-12-23 23:40:56.814690', '2026-12-23 23:40:56.814690'),
(687, 26, 72, '2032-11-23', 275.00, 1, '2032-12-03', '2026-12-23 23:40:56.817555', '2026-12-23 23:40:56.817555'),
(688, 26, 73, '2032-12-23', 275.00, 1, '2033-01-02', '2026-12-23 23:40:56.819174', '2026-12-23 23:40:56.819174'),
(689, 26, 74, '2033-01-23', 275.00, 1, '2033-02-02', '2026-12-23 23:40:56.820599', '2026-12-23 23:40:56.820599'),
(690, 26, 75, '2033-02-23', 275.00, 1, '2033-03-05', '2026-12-23 23:40:56.822128', '2026-12-23 23:40:56.822128'),
(691, 26, 76, '2033-03-23', 275.00, 1, '2033-04-02', '2026-12-23 23:40:56.823549', '2026-12-23 23:40:56.823549'),
(692, 26, 77, '2033-04-23', 275.00, 1, '2033-05-03', '2026-12-23 23:40:56.824878', '2026-12-23 23:40:56.824878'),
(693, 26, 78, '2033-05-23', 275.00, 1, '2033-06-02', '2026-12-23 23:40:56.826630', '2026-12-23 23:40:56.826630'),
(694, 26, 79, '2033-06-23', 275.00, 1, '2033-07-03', '2026-12-23 23:40:56.828276', '2026-12-23 23:40:56.828276'),
(695, 26, 80, '2033-07-23', 275.00, 1, '2033-08-02', '2026-12-23 23:40:56.829562', '2026-12-23 23:40:56.829562'),
(696, 27, 1, '2026-12-23', 1200.00, 1, '2027-01-02', '2026-12-24 01:45:11.474239', '2026-12-24 01:45:11.474239');

INSERT INTO contratos (`id`, `numero_contrato`, `persona_id`, `plan_id`, `sucursal_id`, `empleado_vendedor_id`, `estado_id`, `fecha_inicio`, `fecha_vencimiento`, `precio_contratado`, `mensualidad_pactada`, `notas`, `activo`, `deleted_at`, `created_at`, `updated_at`, `frecuencia_pago`, `mascota_nombre`, `mascota_especie`, `mascota_raza`, `mascota_peso`, `mascota_color_caracteristicas`, `aportacion_diaria`, `condiciones`, `incremento_porcentual_aplicado`) VALUES
(1, 'SHSM-2026-00001', 6, 2, NULL, NULL, 3, '2026-10-17', '2033-06-17', 22000.00, 275.00, NULL, 0, '2026-10-20 18:22:37.729371', '2026-10-17 00:56:29.711684', '2026-10-20 18:22:37.712690', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(2, 'SHSM-2026-00002', 2, 3, NULL, NULL, 3, '2026-10-24', '2031-10-24', 18000.00, 300.00, NULL, 0, '2026-10-24 16:21:12.684975', '2026-10-24 16:13:10.328872', '2026-10-24 16:21:12.654362', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(3, 'SHSM-2026-00003', 2, 2, NULL, NULL, 3, '2026-10-24', '2033-06-24', 22000.00, 275.00, NULL, 0, '2026-10-24 16:24:25.332435', '2026-10-24 16:23:35.578488', '2026-10-24 16:24:25.321044', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(5, 'SHSM-2026-00005', 2, 6, NULL, NULL, 3, '2026-10-24', '2026-11-24', 2500.00, 2500.00, NULL, 0, '2026-10-24 17:03:48.357892', '2026-10-24 16:44:57.196425', '2026-10-24 17:03:48.308451', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(6, 'SHSM-2026-00006', 2, 6, NULL, NULL, 3, '2026-10-24', '2026-11-24', 2500.00, 2500.00, NULL, 0, '2026-10-24 17:06:26.457220', '2026-10-24 17:04:04.146188', '2026-10-24 17:06:26.450578', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(4, 'SHSM-2026-00004', 2, 3, NULL, NULL, 3, '2026-10-24', '2031-10-24', 18000.00, 300.00, NULL, 0, '2026-12-17 22:25:38.198426', '2026-10-24 16:30:23.282430', '2026-12-17 22:25:38.183654', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(7, 'SHSM-2026-00007', 2, 6, NULL, NULL, 3, '2026-10-24', '2027-10-24', 2499.96, 208.33, NULL, 0, '2026-12-17 22:25:40.403623', '2026-10-24 17:13:40.020850', '2026-12-17 22:25:40.389179', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(8, 'SHSM-2026-00008', 2, 5, NULL, NULL, 3, '2026-10-24', '2027-10-24', 1200.00, 50.00, NULL, 0, '2026-12-17 22:25:42.313680', '2026-10-24 17:42:56.571302', '2026-12-17 22:25:42.303289', 'QUINCENAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(10, 'SHSM-2026-00010', 2, 7, NULL, NULL, 3, '2026-10-29', '2027-10-29', 365.00, 30.42, NULL, 0, '2026-12-17 22:25:44.399930', '2026-10-30 00:05:37.528966', '2026-12-17 22:25:44.386062', 'MENSUAL', 'Suki', 'Perro', 'Dalmata', 40.000, 'Es hermoso', 1.00, 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.', 0),
(11, 'SHSM-2026-00011', 2, 7, NULL, NULL, 3, '2026-12-10', '2027-12-10', 365.00, 30.42, NULL, 0, '2026-12-17 22:25:46.073983', '2026-12-10 22:41:21.715292', '2026-12-17 22:25:46.060324', 'MENSUAL', 'Suki', 'Perro', 'Dalmata', 3.000, 'Es hermoso', 1.00, 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.', 0),
(12, 'SHSM-2026-00012', 2, 6, NULL, NULL, 3, '2026-12-17', '2027-12-17', 2499.96, 208.33, NULL, 0, '2026-12-17 22:25:48.074485', '2026-12-17 19:57:26.061732', '2026-12-17 22:25:48.061013', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(13, 'SHSM-2026-00013', 2, 6, NULL, NULL, 3, '2026-12-17', '2027-12-17', 2499.96, 208.33, NULL, 0, '2026-12-17 22:25:49.884020', '2026-12-17 20:13:08.477689', '2026-12-17 22:25:49.869672', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(14, 'SHSM-2026-00014', 2, 3, NULL, NULL, 3, '2026-12-17', '2031-12-17', 18000.00, 300.00, NULL, 0, '2026-12-23 17:33:43.898261', '2026-12-17 22:26:43.140520', '2026-12-23 17:33:43.861602', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(23, 'SHSM-2026-00015', 2, 5, NULL, NULL, 1, '2026-12-23', '2027-12-23', 1200.00, 1200.00, NULL, 1, NULL, '2026-12-23 22:52:23.326759', '2026-12-23 22:52:23.326759', 'ANUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(24, 'SHSM-2026-00016', 2, 5, NULL, NULL, 1, '2026-12-23', '2027-12-23', 1200.00, 25.00, NULL, 1, NULL, '2026-12-23 23:19:55.831885', '2026-12-23 23:19:55.831885', 'SEMANAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(26, 'SHSM-2026-00018', 2, 2, NULL, NULL, 1, '2026-12-23', '2033-08-23', 22000.00, 275.00, NULL, 1, NULL, '2026-12-23 23:40:56.653339', '2026-12-23 23:40:56.653339', 'MENSUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(27, 'SHSM-2026-00019', 20, 5, NULL, NULL, 1, '2026-12-23', '2027-12-23', 1200.00, 1200.00, NULL, 1, NULL, '2026-12-24 01:45:11.464906', '2026-12-24 01:45:11.464906', 'ANUAL', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0);

INSERT INTO documentos (`id`, `contrato_id`, `persona_id`, `tipo_id`, `nombre_archivo`, `ruta_almacenamiento`, `mime_type`, `tamano_bytes`, `activo`, `created_at`, `updated_at`) VALUES
(1, NULL, 6, 1, 'INE.pdf', '/docs/6/INE.pdf', 'application/pdf', 391972, 1, '2026-10-16 18:26:00.341651', '2026-10-16 18:26:00.341651'),
(2, NULL, 6, 2, 'CURP.pdf', '/docs/6/CURP.pdf', 'application/pdf', 391972, 1, '2026-10-16 18:26:04.591058', '2026-10-16 18:26:04.591058'),
(3, NULL, 6, 5, 'COMPROBANTE_DOM.pdf', '/docs/6/COMPROBANTE_DOM.pdf', 'application/pdf', 391972, 1, '2026-10-16 18:26:08.447265', '2026-10-16 18:26:08.447265'),
(4, NULL, 6, 3, 'ACTA_NAC.pdf', '/docs/6/ACTA_NAC.pdf', 'application/pdf', 391972, 1, '2026-10-16 18:26:12.710313', '2026-10-16 18:26:12.710313'),
(5, NULL, 6, 49, 'RFC.pdf', '/docs/6/RFC.pdf', 'application/pdf', 391972, 1, '2026-10-16 18:26:38.198841', '2026-10-16 18:26:38.198841'),
(6, NULL, 2, 1, 'INE.pdf', '/docs/2/INE.pdf', 'application/pdf', 255565, 0, '2026-10-24 16:05:20.067950', '2026-10-24 17:47:51.792161'),
(7, NULL, 2, 2, 'CURP.pdf', '/docs/2/CURP.pdf', 'application/pdf', 255565, 0, '2026-10-24 16:05:24.044411', '2026-10-24 17:47:56.221412'),
(8, NULL, 2, 5, 'COMPROBANTE_DOM.pdf', '/docs/2/COMPROBANTE_DOM.pdf', 'application/pdf', 255565, 0, '2026-10-24 16:05:27.894822', '2026-10-24 17:48:00.868840'),
(9, NULL, 2, 3, 'ACTA_NAC.pdf', '/docs/2/ACTA_NAC.pdf', 'application/pdf', 255565, 0, '2026-10-24 16:05:32.144026', '2026-10-24 17:48:05.297480'),
(11, NULL, 2, 1, 'INE.pdf', '/docs/2/INE.pdf', 'application/pdf', 255565, 0, '2026-10-24 17:47:51.833904', '2026-10-24 17:51:17.837765'),
(15, NULL, 2, 1, 'INE.pdf', '/docs/2/INE.pdf', 'application/pdf', 255565, 1, '2026-10-24 17:51:17.870014', '2026-10-24 17:51:17.870014'),
(12, NULL, 2, 2, 'CURP.pdf', '/docs/2/CURP.pdf', 'application/pdf', 255565, 0, '2026-10-24 17:47:56.233254', '2026-10-24 17:51:22.017552'),
(16, NULL, 2, 2, 'CURP.pdf', '/docs/2/CURP.pdf', 'application/pdf', 255565, 1, '2026-10-24 17:51:22.027868', '2026-10-24 17:51:22.027868'),
(13, NULL, 2, 5, 'COMPROBANTE_DOM.pdf', '/docs/2/COMPROBANTE_DOM.pdf', 'application/pdf', 255565, 0, '2026-10-24 17:48:00.878825', '2026-10-24 17:51:26.005397'),
(17, NULL, 2, 5, 'COMPROBANTE_DOM.pdf', '/docs/2/COMPROBANTE_DOM.pdf', 'application/pdf', 255565, 1, '2026-10-24 17:51:26.017165', '2026-10-24 17:51:26.017165'),
(14, NULL, 2, 3, 'ACTA_NAC.pdf', '/docs/2/ACTA_NAC.pdf', 'application/pdf', 255565, 0, '2026-10-24 17:48:05.316009', '2026-10-24 17:51:30.010773'),
(18, NULL, 2, 3, 'ACTA_NAC.pdf', '/docs/2/ACTA_NAC.pdf', 'application/pdf', 255565, 1, '2026-10-24 17:51:30.023761', '2026-10-24 17:51:30.023761'),
(10, NULL, 2, 49, 'RFC.pdf', '/docs/2/RFC.pdf', 'application/pdf', 255565, 0, '2026-10-24 16:05:36.246485', '2026-10-24 17:51:35.080832'),
(19, NULL, 2, 49, 'RFC.pdf', '/docs/2/RFC.pdf', 'application/pdf', 255565, 1, '2026-10-24 17:51:35.091879', '2026-10-24 17:51:35.091879'),
(37, NULL, 20, 1, 'INE.jpg', '/docs/20/INE.jpg', 'image/jpeg', 386402, 1, '2026-12-24 01:44:29.837064', '2026-12-24 01:44:29.837064');

INSERT INTO estados_contrato (`id`, `clave`, `nombre`, `descripcion`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'VIGENTE', 'Vigente', 'Contrato activo y al corriente', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'SUSPENDIDO', 'Suspendido', 'Pagos atrasados, cobertura en pausa', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'CANCELADO', 'Cancelado', 'Contrato dado de baja', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'SINIESTRADO', 'Siniestrado', 'El servicio ya fue utilizado', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 'VENCIDO', 'Vencido', 'Período de pago concluido, cobertura permanente', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO estados_pago (`id`, `clave`, `nombre`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'PENDIENTE', 'Pendiente', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'PAGADO', 'Pagado', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'VENCIDO', 'Vencido', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'CANCELADO', 'Cancelado', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO metodos_pago (`id`, `clave`, `nombre`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'MERCADO_PAGO', 'Mercado Pago', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'TRANSFERENCIA', 'Transferencia bancaria', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'OXXO', 'Ficha OXXO', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'EFECTIVO', 'Efectivo en sucursal', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 'TARJETA_CREDITO', 'Tarjeta de crédito', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(6, 'TARJETA_DEBITO', 'Tarjeta de débito', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO parentescos (`id`, `clave`, `nombre`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'CONYUGE', 'Cónyuge / Pareja', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'HIJO', 'Hijo(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'PADRE', 'Padre', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'MADRE', 'Madre', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 'HERMANO', 'Hermano(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(6, 'ABUELO', 'Abuelo(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(7, 'NIETO', 'Nieto(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(8, 'TIO', 'Tío(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(9, 'SOBRINO', 'Sobrino(a)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(10, 'OTRO', 'Otro parentesco', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO personas (`id`, `nombre`, `ap_paterno`, `ap_materno`, `fecha_nacimiento`, `sexo`, `curp`, `rfc`, `telefono`, `telefono_alt`, `correo`, `calle`, `numero_ext`, `numero_int`, `colonia`, `municipio`, `estado`, `codigo_postal`, `pais`, `activo`, `deleted_at`, `created_at`, `updated_at`, `foto_url`, `whatsapp_opt_in`) VALUES
(20, 'Armando', 'Rojas Valdez', NULL, '1993-10-26', 'M', 'ROVA931026HVZJLR09', 'ROVA9310262J3', '7821024082', NULL, 'arrova931026@gmail.com', 'Calle Francisco I. Madero', '145', NULL, 'Revolución', 'Poza Rica', 'Veracruz', '93390', 'México', 1, NULL, '2026-12-23 23:59:13.899837', '2026-12-24 00:00:43.257144', NULL, 0),
(8, 'Agente', 'Ventas', 'SHSM', NULL, 'O', NULL, NULL, NULL, NULL, 'agente@shsm.mx', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'México', 0, '2026-10-20 19:11:14.542011', '2026-10-20 19:05:53.619223', '2026-10-20 19:11:14.538812', NULL, 0),
(2, 'Alberto Esteban', 'Vargas', 'Rico', '1990-03-15', 'M', 'VARA900315HVZRCL07', 'VARA900315QK7', '7820001234', NULL, 'alberto.vargas@example.com', 'Calle Magnolia', '125', NULL, 'Reforma', 'Poza Rica de Hidalgo', 'Veracruz', '93340', 'México', 1, NULL, '2026-06-05 00:52:57.147547', '2026-10-27 18:12:17.786967', NULL, 1),
(6, 'Armando', 'Rojas Valdez', NULL, '2026-10-26', NULL, 'ROVA931026HVZJLR08', 'ROVA9310262J2', '7821024082', '7821328811', 'armando.rojas17ce@cenidet.edu.mx', 'Francisco I. Madero', '145', NULL, 'Revolución', 'Poza Rica', 'Veracruz', '93390', 'México', 0, '2026-12-23 18:55:31.927782', '2026-10-16 18:07:57.945408', '2026-12-23 18:55:31.926098', '/profile_pictures/ROVA931026HVZJLR08.png', 0),
(15, 'Suki', 'Mascota', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'México', 0, '2026-12-23 22:18:49.722919', '2026-12-17 19:57:26.344764', '2026-12-23 22:18:49.691966', NULL, 0),
(16, 'gordo', 'Mascota', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'México', 0, '2026-12-23 22:18:54.161237', '2026-12-17 20:13:08.643572', '2026-12-23 22:18:54.147458', NULL, 0),
(17, 'Suki', 'Mascota', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'México', 0, '2026-12-23 22:18:57.449859', '2026-12-23 14:54:43.822600', '2026-12-23 22:18:57.437025', NULL, 0),
(7, 'Administrador', 'Sistema', 'SHSM', NULL, 'O', NULL, NULL, NULL, NULL, 'admin@shsm.mx', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'México', 0, '2026-12-23 22:19:00.578737', '2026-10-20 19:05:53.619223', '2026-12-23 22:19:00.562381', NULL, 0);

INSERT INTO plan_articulos (`plan_id`, `articulo_id`, `cantidad`, `modalidad`) VALUES
(3, 2, 1, NULL),
(3, 7, 1, NULL),
(1, 1, 1, NULL),
(1, 4, 1, NULL),
(1, 9, 1, NULL),
(1, 10, 1, NULL),
(1, 11, 1, NULL),
(2, 1, 1, NULL),
(2, 2, 1, NULL),
(2, 7, 1, NULL),
(2, 10, 1, NULL);

INSERT INTO planes_funerarios (`id`, `nombre`, `descripcion`, `precio_total`, `mensualidad`, `duracion_meses`, `numero_beneficiarios`, `activo`, `created_at`, `updated_at`, `tipo_plan`, `porcentaje_extra_mascota`, `aportacion_diaria`, `condiciones`, `incremento_porcentual_anual`) VALUES
(1, 'Plan Familiar', 'Cubre al titular y hasta 4 beneficiarios. Incluye arreglos florales y capilla 24 h.', 45000.00, 450.00, 100, 4, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780', 'HUMANOS', 0.00, NULL, NULL, 0),
(2, 'Plan Cremación', 'Servicio de cremación, urna de lujo, traslado y trámites incluidos.', 22000.00, 275.00, 80, 1, 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780', 'HUMANOS', 0.00, NULL, NULL, 0),
(5, 'Mutualista', 'Plan mutualista de protección funeraria con aportación anual.', 1200.00, 100.00, 12, 1, 1, '2026-10-20 18:29:28.812109', '2026-10-20 18:29:28.812109', 'MUTUALISTA', 0.00, NULL, NULL, 0),
(3, 'Plan Básico', 'Servicio funerario esencial: ataúd estándar, traslado local, trámites básicos.', 18000.00, 300.00, 60, 1, 1, '2026-06-05 00:30:38.910780', '2026-10-24 15:45:39.051322', 'HUMANOS', 0.00, NULL, NULL, 0),
(6, 'Plán Básico de Previsión de Mascotas', 'Con este plan puedes anticipar la despedida de tus mascotas de la manera mas favorable', 2500.00, 208.33, 12, 1, 1, '2026-10-21 01:07:33.222545', '2026-10-24 17:13:22.158782', 'MASCOTAS', 10.00, NULL, NULL, 0),
(8, 'Plan Premium', 'Incluye Capilla de Velación para mascotas', 365.00, 30.42, 12, 0, 0, '2026-10-29 19:00:34.739476', '2026-10-30 00:16:21.685722', 'MUTUALISTA_MASCOTAS', 0.00, 1.00, 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.', 0),
(7, 'Mutualista de Mascotas Básico', 'Recolección dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura.', 365.00, 30.42, 12, 0, 1, '2026-10-29 18:13:17.284007', '2026-10-29 18:24:36.993302', 'MUTUALISTA_MASCOTAS', 0.00, 1.00, 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.', 0);

INSERT INTO roles (`id`, `clave`, `nombre`, `descripcion`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'ADMIN', 'Administrador', 'Acceso total al sistema', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'AGENTE', 'Agente de ventas', 'Gestiona contratos y cobros', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'CLIENTE', 'Cliente', 'Acceso al portal de cliente', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO sucursales (`id`, `nombre`, `calle`, `numero_ext`, `numero_int`, `colonia`, `municipio`, `estado`, `codigo_postal`, `pais`, `telefono`, `correo`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'Sociedad Humanista Santa Martha – Oficina Central', NULL, NULL, NULL, 'Santa Martha Acatitla', 'Iztapalapa', 'Ciudad de México', '09510', 'México', '5500000000', 'contacto@sociedadhumanistasantamartha.com', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780');

INSERT INTO tipos_documento (`id`, `clave`, `nombre`, `activo`, `created_at`, `updated_at`) VALUES
(1, 'INE', 'Credencial INE / IFE', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(2, 'CURP', 'CURP', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(3, 'ACTA_NAC', 'Acta de nacimiento', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(4, 'CONTRATO_PDF', 'Contrato firmado (PDF)', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(5, 'COMPROBANTE_DOM', 'Comprobante de domicilio', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(6, 'FOTO_PERFIL', 'Fotografía de perfil', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(7, 'ACTA_DEF', 'Acta de defunción', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(8, 'OTRO', 'Otro documento', 1, '2026-06-05 00:30:38.910780', '2026-06-05 00:30:38.910780'),
(49, 'RFC', 'RFC / Constancia de situación fiscal', 1, '2026-07-27 18:29:06.189062', '2026-07-27 18:29:06.189062');

INSERT INTO tokens_sesion (`id`, `usuario_id`, `token`, `tipo`, `expira_en`, `usado`, `created_at`) VALUES
(1, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNjIwNzk2LCJleHAiOjE3ODEyMjU1OTZ9.1bXiVLHem9brh-9B8RzYhfziDRREmWiZze5uuE9NSZXPKUWfWrbf5GvcJnjkx3Wu', 'REFRESH', '2026-06-12 00:53:16.625125', 1, '2026-06-05 00:53:16.637665'),
(2, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNjIxMTA4LCJleHAiOjE3ODEyMjU5MDh9.vZcLNY-9gIvsvXFqLrmTWjyVTnAVwaZJDaMCqzyRkng_HtxWQkj_U_xaIgYaYdqw', 'REFRESH', '2026-06-12 00:58:28.060232', 1, '2026-06-05 00:58:28.060455'),
(4, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNjIyNDg3LCJleHAiOjE3ODEyMjcyODd9.Qq1AWuFC8eMf5Y5jyUtdGq3TQ4O6Y9H6vql_trBjl2uWagqTp3PGW24oTze5vZs4', 'REFRESH', '2026-06-12 01:21:27.028432', 1, '2026-06-05 01:21:27.028638'),
(6, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzIyMDI2LCJleHAiOjE3ODEzMjY4MjZ9.jBa4Z5o-OojAC8WIVKAXEYhEkO_uMKpHyIr9hVYG5GQIO41qC6PtEutbLqecU5pu', 'REFRESH', '2026-06-13 05:00:26.616122', 1, '2026-06-06 05:00:26.616405'),
(7, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzIyMDcyLCJleHAiOjE3ODEzMjY4NzJ9.u-odMzwm__V9BccsGf616CN3lxdvbyYVAPlPfRk6PWQtCi77pCk-76LpUi7RwXNW', 'REFRESH', '2026-06-13 05:01:12.304014', 1, '2026-06-06 05:01:12.304264'),
(8, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzIyMTI4LCJleHAiOjE3ODEzMjY5Mjh9._9hLmPB5C1RTQH9glOLdiahEPmjYaPKIXhwYJVGEIDtrP9_CCwbg87eMM1mGyOxP', 'REFRESH', '2026-06-13 05:02:08.138824', 1, '2026-06-06 05:02:08.139141'),
(9, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzIyNTQwLCJleHAiOjE3ODEzMjczNDB9.j32HNTmxpPUC-Xc6TaLH9r7V-40iefgnfutsrgkL6_qAo58CzDmL492GUq1rzXc4', 'REFRESH', '2026-06-13 05:09:00.752122', 1, '2026-06-06 05:09:00.759309'),
(10, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI0MDExLCJleHAiOjE3ODEzMjg4MTF9.USotA5qJX9gd5Zk-g9mwUwzsI01oitTwBCT79gDWAo65Xlf5hB6z5nZgvishshqx', 'REFRESH', '2026-06-13 05:33:31.163674', 1, '2026-06-06 05:33:31.169165'),
(11, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI0OTQ2LCJleHAiOjE3ODEzMjk3NDZ9.zqYZDLH-bT-xIQjnUWQF8U3F-_9zzzqDGsxXOnXQcbMI-97rOTa_Qdn0bIDpox9A', 'REFRESH', '2026-06-13 05:49:06.322586', 0, '2026-06-06 05:49:06.323887'),
(12, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI1MTcwLCJleHAiOjE3ODEzMjk5NzB9.NGozqg-u6DTHAhl9zxpzXAhCDg98rsLr5GbeRfPqJZuBgQi9m2ucwmNgtEkn2CEq', 'REFRESH', '2026-06-13 05:52:50.962859', 1, '2026-06-06 05:52:50.963216'),
(13, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI1NTQ0LCJleHAiOjE3ODEzMzAzNDR9.P5CSBHfFJP3NfKgEzbFOw42DLC6lGfAYFjJ4zPA21yAJAgjYFoC_nEWDys2tz99p', 'REFRESH', '2026-06-13 05:59:04.400924', 0, '2026-06-06 05:59:04.401238'),
(14, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI3MjY5LCJleHAiOjE3ODEzMzIwNjl9.sUHeCwlrKcZUIE-2Rincxs5reVNwoWMOMOaQupZC9ZfQKDhAyR9AKyhDpRmCaOiS', 'REFRESH', '2026-06-13 06:27:49.923276', 1, '2026-06-06 06:27:49.924973'),
(16, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI4MjQ4LCJleHAiOjE3ODEzMzMwNDh9.99n7Girg_9VZSPQ3VC15KVTsJhBx3bL9NWyDfdy8zaAgfuxAJCL0y-0AXFqPOvNg', 'REFRESH', '2026-06-13 06:44:08.301890', 1, '2026-06-06 06:44:08.303402'),
(19, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI5NDEzLCJleHAiOjE3ODEzMzQyMTN9.Etmp7vzdqbFQZKwaoG_EisMfoXJRtt6VnbHrSkp006YwLJBVibfbOG8Kwqogd2zR', 'REFRESH', '2026-06-13 07:03:33.557124', 1, '2026-06-06 07:03:33.557334'),
(20, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI5NDI3LCJleHAiOjE3ODEzMzQyMjd9._tHwMd8UXak8-lNqubMOkGyCmTE-QCQFPuNRIDA9dOvN1fd3oczkIl9oO6VrX-Ry', 'REFRESH', '2026-06-13 07:03:47.865818', 1, '2026-06-06 07:03:47.866110'),
(21, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzI5NTA0LCJleHAiOjE3ODEzMzQzMDR9.jdKBCU6UcqPXQhFUMZZBPhgp-PE77uScJzMnGf5QmlnFx7lxaZmmijyB8WmRZP9T', 'REFRESH', '2026-06-13 07:05:04.215326', 1, '2026-06-06 07:05:04.215911'),
(22, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzMwMjA3LCJleHAiOjE3ODEzMzUwMDd9.G5PvtoS7HmGJDfccpbtUesOonWROIeNkcKgJHcsvRf_GJPYx0-WoS3Ti8wdSxqSc', 'REFRESH', '2026-06-13 07:16:47.764316', 0, '2026-06-06 07:16:47.765044'),
(23, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzMxMjYyLCJleHAiOjE3ODEzMzYwNjJ9.lmWbs-SbXQEU7zHFav-QbGcCt3aAR25V80oYglCSypH-E5OgEAGdgTicrwiVKG2v', 'REFRESH', '2026-06-13 07:34:22.071895', 1, '2026-06-06 07:34:22.073648'),
(24, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwNzMxMzI3LCJleHAiOjE3ODEzMzYxMjd9.nXXpTBNHMBuL0JJsPAwYanJjuLzPsUfNrNKJ8i8IcjvxMUckLWxCNye2JAd15Dp8', 'REFRESH', '2026-06-13 07:35:27.159001', 1, '2026-06-06 07:35:27.166019'),
(25, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA3NTM3LCJleHAiOjE3ODE0MTIzMzd9.aATxXloWQ9-bTAhgp-K2eOQyuQeJg3U-7bPJSg0L6HyyUj4c5AnQ6IOEDvTsdeM8', 'REFRESH', '2026-06-14 04:45:37.391240', 1, '2026-06-07 04:45:37.400698'),
(28, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA3Nzg3LCJleHAiOjE3ODE0MTI1ODd9.JqkypNjEKEbSPYgaLcnhPGOY3AFFAwUqBfrKH1jNzyX5F_FMWeF6VGA43T1ZBFcX', 'REFRESH', '2026-06-14 04:49:47.168478', 1, '2026-06-07 04:49:47.168765'),
(29, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA4MDIxLCJleHAiOjE3ODE0MTI4MjF9.2erUg0LQoYkdI1Htll2QNT2jOIs6tC67nO5HHCZ5qAoWadJQ5ELmUHzt3TY4zPIF', 'REFRESH', '2026-06-14 04:53:41.219127', 1, '2026-06-07 04:53:41.219340'),
(32, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA4MTAwLCJleHAiOjE3ODE0MTI5MDB9.juztvOmtcBrHp2WktvLfrGQhKLv6HLKtnSlj98d3bdFw3OOshxeRaddCZi394-mr', 'REFRESH', '2026-06-14 04:55:00.204097', 1, '2026-06-07 04:55:00.204330'),
(33, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA4MTUxLCJleHAiOjE3ODE0MTI5NTF9.jNR5FlFAFQb9QHkuCU5jG-cztBJtr2ElIqPwFS4cdLLWj9S7gQXwkQ8IcMZNKCwc', 'REFRESH', '2026-06-14 04:55:51.644728', 1, '2026-06-07 04:55:51.645168'),
(35, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODA5MzgwLCJleHAiOjE3ODE0MTQxODB9.z05PMRC67U_IZ7a1roDxgg7OdJK-tOMnEhKSU3tEc-vXBMiyaAraDSEjTPk-pclV', 'REFRESH', '2026-06-14 05:16:20.941344', 0, '2026-06-07 05:16:20.941576'),
(36, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODEwNjk0LCJleHAiOjE3ODE0MTU0OTR9.RKNl3sSJL1EYz754j7kVTaz-Vvq97ZzCNVGBtg07h8p3rNMb1fs2lZ3T6kZTnDjk', 'REFRESH', '2026-06-14 05:38:14.723849', 1, '2026-06-07 05:38:14.725294'),
(37, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODEwNzIyLCJleHAiOjE3ODE0MTU1MjJ9.sabJ8-xlHcmQY3qcoC2VMtBmpAp2Kh5xA4XjYesGHIloIfifF0w_E1CVKM-aB9wo', 'REFRESH', '2026-06-14 05:38:42.189122', 0, '2026-06-07 05:38:42.189323'),
(39, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODEwNzczLCJleHAiOjE3ODE0MTU1NzN9.3GsKShWa9evGfLL71fmpr6nj1oDxZFv70GsmaCAm7AFEBPc0SCI-aSG5QWcWCE_s', 'REFRESH', '2026-06-14 05:39:33.954261', 0, '2026-06-07 05:39:33.954654'),
(40, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODEwODk2LCJleHAiOjE3ODE0MTU2OTZ9.jx6wCbZie2tpU6gEwfVI6Hs7LjiZpvZv_T7I20n8cal509eTZnEsLPZiVpdwV_nY', 'REFRESH', '2026-06-14 05:41:36.420488', 1, '2026-06-07 05:41:36.428804'),
(42, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODExMzY2LCJleHAiOjE3ODE0MTYxNjZ9.StzZzMndWFy-gmIUPtPOL6el0eMyDP6mxwOPl-tgdFUTVOoDmw-pjxFPCZ-QKyz7', 'REFRESH', '2026-06-14 05:49:27.014014', 1, '2026-06-07 05:49:27.031375'),
(44, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODExNjI5LCJleHAiOjE3ODE0MTY0Mjl9.IHcvAoDp0_3qIkE6rfn8Pme0tQRq9wSs1SAzSCILNPvnFjQOlYtdCg1o5RSXiFOT', 'REFRESH', '2026-06-14 05:53:49.089218', 1, '2026-06-07 05:53:49.089505'),
(47, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODE0ODUwLCJleHAiOjE3ODE0MTk2NTB9.X4UiZTFXBizbmH2H1a3H36zTNrS6RVTsHpGNJWbga70hQCYe5XlIbWROPoShPOj_', 'REFRESH', '2026-06-14 06:47:30.174692', 1, '2026-06-07 06:47:30.174912'),
(49, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODE3MTk0LCJleHAiOjE3ODE0MjE5OTR9.3WQZVJWzKw8Y8cNPK6fu_8_hsO8cxIQ25C-r6HwkL5nBa6GKdMVAgMyWXJxZmwHC', 'REFRESH', '2026-06-14 07:26:34.023563', 1, '2026-06-07 07:26:34.024217'),
(51, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODE5NjgwLCJleHAiOjE3ODE0MjQ0ODB9.fQF_-OOuZsbkiHbAMdakL5YWExXp7NWQVvoWW3U67lS23NO6nlhonkx4zdQzd9G0', 'REFRESH', '2026-06-14 08:08:00.714422', 1, '2026-06-07 08:08:00.725232'),
(52, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODE5NzMxLCJleHAiOjE3ODE0MjQ1MzF9.PkbiXHHF2hCASYrr6PptOcO7N6xlcQEKRB8TPg5EhTY2i43ccX8tm3GwHYMBGSbi', 'REFRESH', '2026-06-14 08:08:51.036522', 1, '2026-06-07 08:08:51.036783'),
(53, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODE5NzkxLCJleHAiOjE3ODE0MjQ1OTF9.xvY2LxMQ8Kip5Vbo2ZLCspyKAswDZmpAn7ttRKiySJI8GNh9Te1jUoeINmnKB5dl', 'REFRESH', '2026-06-14 08:09:51.510443', 0, '2026-06-07 08:09:51.513163'),
(54, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIwMzEwLCJleHAiOjE3ODE0MjUxMTB9._1BG0bYMD3pZK0yG2lBKa_YgYaR_hagmt_FixKiy6LLLG9TKRaU2_vUxUhaVyVHD', 'REFRESH', '2026-06-14 08:18:30.852949', 1, '2026-06-07 08:18:30.860034'),
(55, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIwNzY1LCJleHAiOjE3ODE0MjU1NjV9.uAOxG10a19G832Z5z-18x2t2U3Du0jpr40mJpO57ooYHR3ubudO5_ZcpBVmpmx3O', 'REFRESH', '2026-06-14 08:26:05.205000', 1, '2026-06-07 08:26:05.207040'),
(57, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIxMTEwLCJleHAiOjE3ODE0MjU5MTB9.y4Acbbjqtg-B6P2FDjHsQYo4XXMQIWrC0993HFTx21-M6SsWWKB_4M1htjXSYptz', 'REFRESH', '2026-06-14 08:31:50.783091', 1, '2026-06-07 08:31:50.783342'),
(56, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIxMDgxLCJleHAiOjE3ODE0MjU4ODF9._0a1tIh3qGpElwveR0QcNstrf5BO7cbaxTU6yU-gr6V7t-TsnKWLGhi0XKgR_WPZ', 'REFRESH', '2026-06-14 08:31:21.395779', 1, '2026-06-07 08:31:21.404633'),
(61, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIyNTExLCJleHAiOjE3ODE0MjczMTF9.i9uSd2jN1ZZEEl--v8XhW6iqukfO-oZQh0JIWUh06uCNqwEMY54cZcnf-5Ud-vjb', 'REFRESH', '2026-06-14 08:55:11.500625', 1, '2026-06-07 08:55:11.508077'),
(60, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIyNDI0LCJleHAiOjE3ODE0MjcyMjR9.Sks0HGPdKu1meLXOwvCgKhaX7LAv5aGnX2G0mrYvaK21GsRMtz7ehDBLpd1t8n2v', 'REFRESH', '2026-06-14 08:53:44.314756', 1, '2026-06-07 08:53:44.315471'),
(89, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0MTUxLCJleHAiOjE3OTMxMjg5NTF9.4y5vZS1eSvjI9znjScE7q-kT_9r0bTeNSQ-i_QoKCbDLLMz1lZlRAHQsD2jJ8k-a', 'REFRESH', '2026-10-27 19:22:31.032888', 1, '2026-10-20 19:22:31.035250'),
(64, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIzNDg1LCJleHAiOjE3ODE0MjgyODV9.8H3KCp1Fg1YFNLJirwkMY4E_8kuaRdO8N-qz8UZfx7TUASFeh0SfHH0rLWPdbbF4', 'REFRESH', '2026-06-14 09:11:25.869548', 1, '2026-06-07 09:11:25.869784'),
(65, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIzNjMxLCJleHAiOjE3ODE0Mjg0MzF9.B-EGbgQ5WhhHipTYc83hCB7jW77V7MNidYS5yilWqi4xonZjj5kWU13C_RI3ML9y', 'REFRESH', '2026-06-14 09:13:51.942629', 0, '2026-06-07 09:13:51.942901'),
(66, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODIzNzYyLCJleHAiOjE3ODE0Mjg1NjJ9.KKbEo8_BtRqVMZ2Xlo1t9owrkXPn0LfbQkJ-mwoMmstwHnSse2WYasj7T8hfF9wA', 'REFRESH', '2026-06-14 09:16:02.348668', 0, '2026-06-07 09:16:02.348898'),
(90, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0NTU2LCJleHAiOjE3OTMxMjkzNTZ9.ehFB6Eq0vTUfmlCR7X_Binjp4_6n3K6tFQX24Vl-lcPGORqhTdHp6esIc97hRZXt', 'REFRESH', '2026-10-27 19:29:16.536597', 1, '2026-10-20 19:29:16.543661'),
(69, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODk4NjQwLCJleHAiOjE3ODE1MDM0NDB9.LCUO1uSq30Vumim5XGWhhDVFQGpUDTPym9LM2HJQXNdhGv7qbr1JwOJ7G91FwWlc', 'REFRESH', '2026-06-15 06:04:00.836128', 1, '2026-06-08 06:04:00.843533'),
(71, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzgwODk4OTY5LCJleHAiOjE3ODE1MDM3Njl9.nH6tlksXq5wrz8e8BMJhi3LRrDNsq4Kc9jMdcQEMtFVVVbHl1AJeSo_1IcnxlnVL', 'REFRESH', '2026-06-15 06:09:29.385099', 0, '2026-06-08 06:09:29.385351'),
(91, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0NTYzLCJleHAiOjE3OTMxMjkzNjN9.7MB8GrZlIudfEZWCUG5Kr7ydKf4NUyM2ZXR3dS_BXtgBGqpro9OW5myTcdrpbdtj', 'REFRESH', '2026-10-27 19:29:23.206248', 1, '2026-10-20 19:29:23.206575'),
(92, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0ODA2LCJleHAiOjE3OTMxMjk2MDZ9.lsyY_d1eYXhj9-4MlCg6lYqYk6acPaGfGAE6wNaDzInI1c22nrvINYi3vBDJ0Ori', 'REFRESH', '2026-10-27 19:33:26.262172', 1, '2026-10-20 19:33:26.270154'),
(76, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyMTc0MDc4LCJleHAiOjE3OTI3Nzg4Nzh9.tTBmUgFdCdYFsMqFpZxfGcEVIoZnSTaUc8CxujpE6j58IsvbCuGlNXP4Q363_3zb', 'REFRESH', '2026-10-23 18:07:58.448422', 1, '2026-10-16 18:07:58.448771'),
(77, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyMTc1NDY4LCJleHAiOjE3OTI3ODAyNjh9.0EAZw7uJvjI3FX_FtnDmGHZMb0ks8JhzjITDTTdjRJMntj51uF83VlOGLaDY7ed9', 'REFRESH', '2026-10-23 18:31:08.475982', 0, '2026-10-16 18:31:08.476560'),
(78, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyMTk2NDU0LCJleHAiOjE3OTI4MDEyNTR9.ppRwmKV1w4jmzHOtgEjfOGcLLcole42lmt36R0W5PXkF0tIQ1iRGrDrMRUtallF4', 'REFRESH', '2026-10-24 00:20:54.059387', 1, '2026-10-17 00:20:54.067771'),
(79, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTE5Nzk3LCJleHAiOjE3OTMxMjQ1OTd9.p2TZzJukAm5m-7H7SLIJGfFxFY2_beU9mPg_CHtjaG-vt73JI7HvwLRXYJw34F7u', 'REFRESH', '2026-10-27 18:09:57.528442', 1, '2026-10-20 18:09:57.534023'),
(80, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIwMzY0LCJleHAiOjE3OTMxMjUxNjR9.WrtoUT6kPZTtwgNhpfTmobZ5hHJ2YzXt5GLD0c0pAMtAuL1KgqdMyuXQScoe6mWv', 'REFRESH', '2026-10-27 18:19:24.341889', 0, '2026-10-20 18:19:24.350955'),
(82, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIwNTM5LCJleHAiOjE3OTMxMjUzMzl9.us8fYn_KXA3D2gYqpV-RjDPtPv3NHhkH3_Cv7UY891E7tPP81-0rJr1T5vTyN-ZD', 'REFRESH', '2026-10-27 18:22:19.212313', 0, '2026-10-20 18:22:19.212571'),
(81, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIwNTM0LCJleHAiOjE3OTMxMjUzMzR9.QDmWD9LYNYibU4yRod619QorovHwuiAGwYoB0d407uAW-sTP9eKIYx0oVZBq30Vg', 'REFRESH', '2026-10-27 18:22:14.570875', 1, '2026-10-20 18:22:14.571381'),
(83, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIwNTcwLCJleHAiOjE3OTMxMjUzNzB9.2c3V7BjpfQB8ToQFLHk6vcGfTaXjE1xNLr6sRjqNM9nlveY0Ll74hwBdCKW61oUR', 'REFRESH', '2026-10-27 18:22:50.672505', 0, '2026-10-20 18:22:50.672848'),
(84, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIyODY0LCJleHAiOjE3OTMxMjc2NjR9.F6puiP-xQM-mqIwC5B2HYrAj-6bHLpNp5RZGPLJXC8Fhb7tI8OAcSuIzDooRbDd9', 'REFRESH', '2026-10-27 19:01:04.660425', 1, '2026-10-20 19:01:04.667704'),
(85, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIzMDQ3LCJleHAiOjE3OTMxMjc4NDd9.wBwbeUoJMHVU8sUaRFF4c5w6CqNZxl9q7IiwXhLKRGinHmGvWEivXiXtWq_WveWu', 'REFRESH', '2026-10-27 19:04:07.820178', 1, '2026-10-20 19:04:07.823816'),
(86, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIzMTYzLCJleHAiOjE3OTMxMjc5NjN9.KSzb9pDVTrJJk2OnDFcdgopIXzI9w2AIWwz0hX3Ht7Q1-ZY0IWFO9xQTLfNeJDrF', 'REFRESH', '2026-10-27 19:06:03.690118', 1, '2026-10-20 19:06:03.690465'),
(87, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIzMjg3LCJleHAiOjE3OTMxMjgwODd9.ilduJ2kVFJMvSCWN0uBLYBTd9qhx9Pp-to4BJLx5ONgtyLDwVB3r2PRMC5Vo2PS9', 'REFRESH', '2026-10-27 19:08:07.607121', 1, '2026-10-20 19:08:07.607343'),
(88, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTIzNjQ3LCJleHAiOjE3OTMxMjg0NDd9.m5udMDHY6bFoZNFyMdJahLftGv49cz0OQdE2KwY6BxI0zYKSHRpotl3Q7QgrUTlM', 'REFRESH', '2026-10-27 19:14:07.415624', 1, '2026-10-20 19:14:07.415905'),
(94, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0ODM2LCJleHAiOjE3OTMxMjk2MzZ9.0y30vjVOq7R5rNgF0NKAYpxekMLjPLhMDGL2U-x6y9OV5jfjkMnMZmFoaOU7qO5k', 'REFRESH', '2026-10-27 19:33:56.157525', 1, '2026-10-20 19:33:56.157865'),
(96, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI0OTIzLCJleHAiOjE3OTMxMjk3MjN9.vwYk0s_0Tx9L9BPX8J2WWcwxAFuT3RUzZlDxPeJUdmoJ24FSKmzvsApwf0-5G89y', 'REFRESH', '2026-10-27 19:35:23.320254', 1, '2026-10-20 19:35:23.320485'),
(99, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI1MTM4LCJleHAiOjE3OTMxMjk5Mzh9.cwkkAql2XW5tK_hvhEz3gkANUp73sNHUYKmyP0KTE9c0TysYEtoAibVnTh0nz4pK', 'REFRESH', '2026-10-27 19:38:58.957753', 0, '2026-10-20 19:38:58.957945'),
(101, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI1MTc0LCJleHAiOjE3OTMxMjk5NzR9.axdlgsv7WskTQbtMB9KQFMqNmfE7_iuk51nR1usraDTDMJIFkYD05RDUcmnEIjhl', 'REFRESH', '2026-10-27 19:39:34.721123', 1, '2026-10-20 19:39:34.721327'),
(104, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI2MTAzLCJleHAiOjE3OTMxMzA5MDN9.PbOtg_om1VYc1Sh26sMEOYtRbdpNfqVF8wnh-XJSc9pJ7F6oSBrCfcOhlWa-YQ9e', 'REFRESH', '2026-10-27 19:55:03.023810', 0, '2026-10-20 19:55:03.024147'),
(105, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI2MzI3LCJleHAiOjE3OTMxMzExMjd9.nxYJx4j2S-aholT1m9rQF6DPB8iP8lP0MNINC1PfcbUaQFjQtBT0fKaH4dR5huwb', 'REFRESH', '2026-10-27 19:58:47.037752', 1, '2026-10-20 19:58:47.047184'),
(107, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTI2NDA1LCJleHAiOjE3OTMxMzEyMDV9.5GpYLUcAaAJcau2z4IigWSp94gg0xIlTipDw8_cH4xNJcvSfp0kBi4qNLyrgrd01', 'REFRESH', '2026-10-27 20:00:05.220908', 1, '2026-10-20 20:00:05.221165'),
(109, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ0MTU1LCJleHAiOjE3OTMxNDg5NTV9.dlfyTcXXajCCZJJ_iasyXb4Mr_soTCLHCIrn-fXaDF1wKmsb9jRrjyMGuFJGoNrv', 'REFRESH', '2026-10-28 00:55:55.358801', 1, '2026-10-21 00:55:55.360884'),
(111, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ0MjAwLCJleHAiOjE3OTMxNDkwMDB9.uvdciFBstautzJ8dqHb8byxC3soT8MjzZlktuzhxZDeSP_O2J4lh02FULUj2aGhU', 'REFRESH', '2026-10-28 00:56:40.659608', 1, '2026-10-21 00:56:40.659862'),
(112, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ0MjcwLCJleHAiOjE3OTMxNDkwNzB9.0Sc4UfMDnyWBjY-hre6spC1h6UPoy0hZfb28QuC9rHQ94NwhPn3VIzXTXBST4ZBB', 'REFRESH', '2026-10-28 00:57:50.104090', 0, '2026-10-21 00:57:50.113696'),
(113, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ0Nzg4LCJleHAiOjE3OTMxNDk1ODh9.e3kpGyN4P59DpBCsuXrSKKpY5c0RrPJEGe7-Yiy2LM5uywcQxGFfIoflTYNe00G7', 'REFRESH', '2026-10-28 01:06:28.828250', 1, '2026-10-21 01:06:28.837018'),
(115, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ0OTM3LCJleHAiOjE3OTMxNDk3Mzd9.4yZYLFKcCT5LDBTQ8GQz1ZxBUXa3kLSN_A97k5CgSSw5587qzIasIdomkTs71wGt', 'REFRESH', '2026-10-28 01:08:57.116664', 1, '2026-10-21 01:08:57.116909'),
(117, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyNTQ2MDkzLCJleHAiOjE3OTMxNTA4OTN9.DAPeH3nbtIc-VniHBKFoua5Fi6Zx-wcRNK31x3ZJ-ryxNUwN23gOtQOHrXsb5hfC', 'REFRESH', '2026-10-28 01:28:13.851905', 1, '2026-10-21 01:28:13.852094'),
(119, 4, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcm1hbmRvLnJvamFzMTdjZUBjZW5pZGV0LmVkdS5teCIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyODU0MTkxLCJleHAiOjE3OTM0NTg5OTF9.qZ00m5b0u__dHl2RJ-zh_6jORX5PMUHRfUaKsWvVDM2K81Wf44nSkluRqA5JStF3', 'REFRESH', '2026-10-31 15:03:11.779690', 1, '2026-10-24 15:03:11.780036'),
(120, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyODU0MjQ2LCJleHAiOjE3OTM0NTkwNDZ9.bUhQVX_jAhIBUCJWJz-sMadMIjSdyypyb0I0hbQOo9qAyQXmocU2Qop2leL0vJnx', 'REFRESH', '2026-10-31 15:04:06.582311', 0, '2026-10-24 15:04:06.582531'),
(121, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyODYwMjIxLCJleHAiOjE3OTM0NjUwMjF9.vK0YJyfqHcVPFWSdboOf68ll6S_Z92z6MBUDN7Ivpjr7bst9MJSOVtcmntG0ObA-', 'REFRESH', '2026-10-31 16:43:41.923722', 1, '2026-10-24 16:43:41.934359'),
(123, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkyODY0NDgwLCJleHAiOjE3OTM0NjkyODB9.Otu9hk4jusj9aX_UaIMNx22HwCuSy6h97xK-MTbonw_5G0GOi8yA8DIgU2k0PlMX', 'REFRESH', '2026-10-31 17:54:40.185381', 0, '2026-10-24 17:54:40.185611'),
(125, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkzMTIzNjU5LCJleHAiOjE3OTM3Mjg0NTl9.yV8cFHzX_9H9ookyPxUNP5qHjHn_k7FR9AQiNzt4v-ZEQwmN2DgNAeJdOfS4xbWp', 'REFRESH', '2026-11-03 17:54:19.634890', 0, '2026-10-27 17:54:19.635174'),
(126, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkzMTIzNzAwLCJleHAiOjE3OTM3Mjg1MDB9.MPrJjZPbswgT_-n2-QdIuBeBjoitOnnAz6EtuRgFoNeWgw32rHTozADztUsL_2RZ', 'REFRESH', '2026-11-03 17:55:00.355319', 0, '2026-10-27 17:55:00.355532'),
(128, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkzMjk3NjUwLCJleHAiOjE3OTM5MDI0NTB9.m9jEwi08IKC7SZ2VcHZEzs17CZo6OsVsYGrtF4zSWYw5dLY0bjSgCEwo7mmL2ECf', 'REFRESH', '2026-11-05 18:14:10.945020', 1, '2026-10-29 18:14:10.947250'),
(130, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkzMzEzNjE4LCJleHAiOjE3OTM5MTg0MTh9.2_NRaVOCA4r0Upggk4O_Pmn0OhDD6jA762U5wpL2PWYy9sXQi3Q6wOT6WWs9T1jS', 'REFRESH', '2026-11-05 22:40:18.486583', 1, '2026-10-29 22:40:18.486790'),
(131, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzkzMzE5MzU5LCJleHAiOjE3OTM5MjQxNTl9.AODW4fctG0xqDA7kkZIw7sO_PZ53NAKKxBo9Nv_tSJMqg4PPoRveqCjRZlcsoIIZ', 'REFRESH', '2026-11-06 00:15:59.922962', 0, '2026-10-30 00:15:59.923772'),
(133, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2Njg5MTc1LCJleHAiOjE3OTcyOTM5NzV9.Q3nffoplYRUZvwxHsJzcvhGNssE69uS6szBRX7z_Zlgs0gveeA_8l_-kBAGzirHa', 'REFRESH', '2026-12-15 00:19:35.705425', 1, '2026-12-08 00:19:35.705660'),
(134, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2Njg5NDY1LCJleHAiOjE3OTcyOTQyNjV9.J6u7dAIDIi5WGgJqgqht3tO9BRdSR5ioHKXHyuvooUJTjbxaqxnF7ZpmYtAHAC_T', 'REFRESH', '2026-12-15 00:24:25.351483', 1, '2026-12-08 00:24:25.351688'),
(135, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2Njg5NzkxLCJleHAiOjE3OTcyOTQ1OTF9.40V9xsF98eVyCdRksCQWj_sjRtaqAwL1_hOn0o-laCPcI0kpsYmPfSeM90mBtc7R', 'REFRESH', '2026-12-15 00:29:51.805147', 1, '2026-12-08 00:29:51.805449'),
(136, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2Njg5ODMzLCJleHAiOjE3OTcyOTQ2MzN9.HeeujB43h0XweaO2nc5rvNVyef0kF0fo2rFDQN56lvygoOEeDykqQOTV02y_ihWa', 'REFRESH', '2026-12-15 00:30:33.893893', 1, '2026-12-08 00:30:33.894264'),
(138, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2NjkwMzM5LCJleHAiOjE3OTcyOTUxMzl9.V1afQ-jEKXMJdw3WPmAEl4BY0prqjGLvbSt37IA3nJALrKhAxDuq-lhDegAEob_c', 'REFRESH', '2026-12-15 00:38:59.161976', 1, '2026-12-08 00:38:59.162228'),
(140, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2NjkwNjAwLCJleHAiOjE3OTcyOTU0MDB9.1Rz4i9rANNDWTotj9tfZnSI2FIOCrsOLIUgbuapHeN55iD4kDWWGfPW6Vr6jWBmZ', 'REFRESH', '2026-12-15 00:43:20.496463', 1, '2026-12-08 00:43:20.496744'),
(142, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2NjkxMDMzLCJleHAiOjE3OTcyOTU4MzN9.GveKRJ7gari8_dDoFjU0XddyHj3DgaQt5tcpOkgzLQmL1tpiUYVo1vm-iHVMjllE', 'REFRESH', '2026-12-15 00:50:33.807395', 1, '2026-12-08 00:50:33.807579'),
(148, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2NzM5NjY3LCJleHAiOjE3OTczNDQ0Njd9.YSDGoNZ0clSWmpDxX_HN6hJC3NiU1i3Iq-JbdRU5jHLcupbvORRMLD7CX3wv9wzs', 'REFRESH', '2026-12-15 14:21:07.170864', 1, '2026-12-08 14:21:07.171046'),
(151, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2ODYyMjU5LCJleHAiOjE3OTc0NjcwNTl9.mE7Quc71GEZJXnvoFt2U9w4Nb-gxYCN0oTHuvpimZpAg5Qqj7dRbFnzwbHtwSFnf', 'REFRESH', '2026-12-17 00:24:19.497776', 1, '2026-12-10 00:24:19.525040'),
(153, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2OTQyMTU4LCJleHAiOjE3OTc1NDY5NTh9.--8TsEEE4wqYe3IaTiR-r-3GElHs2ZVFZlca010bI99cLKnFAbOYX5Zyq-lAd0L6', 'REFRESH', '2026-12-17 22:35:58.295309', 0, '2026-12-10 22:35:58.305591'),
(152, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2OTQxMTEzLCJleHAiOjE3OTc1NDU5MTN9._X2vd6PumfrJ0uxIlcYyalXp-YRf2BkOgVXHHy07lrffVpjDn7TtE9D-zmBH6N2_', 'REFRESH', '2026-12-17 22:18:33.978550', 1, '2026-12-10 22:18:33.984910'),
(154, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk2OTQyNDIxLCJleHAiOjE3OTc1NDcyMjF9.VPS3AeHK2Y1pEJtz77hsgdYyL23NdlmxpPb_L869vUduk4Ird-J0Bhd349evB2cb', 'REFRESH', '2026-12-17 22:40:21.748177', 0, '2026-12-10 22:40:21.750714'),
(155, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk3NTM0OTM3LCJleHAiOjE3OTgxMzk3Mzd9.tKh206RMt7o4IIGphKMIbbyRvNxApapQSUxGAL4tYbTpDd5YLhJeOimtj9UCmN7Q', 'REFRESH', '2026-12-24 19:15:37.977635', 1, '2026-12-17 19:15:37.981977'),
(156, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk3NTM4ODE0LCJleHAiOjE3OTgxNDM2MTR9.NSwydjcV5I4m9xFYXomKgcy9g_zVUsghXvvAN7mWGRsJ2YtfnoXiUFyG-30efrqv', 'REFRESH', '2026-12-24 20:20:14.989897', 0, '2026-12-17 20:20:14.990206');

INSERT INTO tokens_sesion (`id`, `usuario_id`, `token`, `tipo`, `expira_en`, `usado`, `created_at`) VALUES
(176, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDY4NTE3LCJleHAiOjE3OTg2NzMzMTd9.OJp5t4UZj0SGhyS0WRI2GKAo_jbAzvanfkRACQ3mWmJoXN0VrmWs9FZ8KTwSbtHx', 'REFRESH', '2026-12-30 23:28:37.726702', 1, '2026-12-23 23:28:37.727029'),
(159, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDQ3MTk0LCJleHAiOjE3OTg2NTE5OTR9.__FyAk7LX0RHBwq-LmvDEnYFVBWVhqSkQnq3pjqhEWI3vnmxAxLLKLVdDH_JFKpR', 'REFRESH', '2026-12-30 17:33:14.787577', 1, '2026-12-23 17:33:14.790936'),
(160, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDQ3MjExLCJleHAiOjE3OTg2NTIwMTF9.rd982eqtMV_4EldOdgGvfErSTeN-kcaTC7MYO8iTNY2_nwD2eqH8Wzr8zk5TBvCc', 'REFRESH', '2026-12-30 17:33:31.071665', 1, '2026-12-23 17:33:31.071875'),
(161, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDQ3MjQyLCJleHAiOjE3OTg2NTIwNDJ9.WCY4AX8zQWgqKI05IaAb-rWGnlC7bPlajCLrSgiElF7e5gtB3izk0j7UhkxJuvIB', 'REFRESH', '2026-12-30 17:34:02.841824', 1, '2026-12-23 17:34:02.841978'),
(165, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyMDY1LCJleHAiOjE3OTg2NTY4NjV9.rGQ9mlX65QlmRAlbhfdRl6LhJqzszkwJKvB8PmZhHWDcN1AcAsAjG62R732gPtvT', 'REFRESH', '2026-12-30 18:54:25.279404', 0, '2026-12-23 18:54:25.280241'),
(164, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUxNDA5LCJleHAiOjE3OTg2NTYyMDl9.Wg9ekQmkwf9rUpbsu6soUK9lmzfdeCymjoxArQA3NEqmHdl799I3fXo8vQmPykaq', 'REFRESH', '2026-12-30 18:43:29.438888', 1, '2026-12-23 18:43:29.439071'),
(166, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyMzIxLCJleHAiOjE3OTg2NTcxMjF9.OB8a-7sK9D8pPnnokOsQewXbJRt7UNX0FQHMpLTqxwNR1rL0RGb_F6b7HLbG8fHT', 'REFRESH', '2026-12-30 18:58:41.915104', 1, '2026-12-23 18:58:41.915279'),
(167, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyMzU2LCJleHAiOjE3OTg2NTcxNTZ9.jTZ0FU_kPguHAHzXe09pclp7-_gX1cl0dbfhpw8Ncxqz-PpuuJr5K6nil6moP2j9', 'REFRESH', '2026-12-30 18:59:16.603103', 1, '2026-12-23 18:59:16.603282'),
(168, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyMzg3LCJleHAiOjE3OTg2NTcxODd9.n2uVGeUCcDAhVWRRHqdl_dHKIHRLP_OpSFmjx8bjZbB83NgfyQc50vaOF-uX4vUh', 'REFRESH', '2026-12-30 18:59:47.207054', 1, '2026-12-23 18:59:47.207221'),
(170, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyNDIwLCJleHAiOjE3OTg2NTcyMjB9.8wBLbP_E5HVp9ZdVZeUuGGsQ6PDDlrU8GUW-ZkR0SG5ctwm5bLlOQVERxSy0Rj_Y', 'REFRESH', '2026-12-30 19:00:20.913294', 1, '2026-12-23 19:00:20.913477'),
(178, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDY4OTk5LCJleHAiOjE3OTg2NzM3OTl9.mpgYnBFb3kQ_4P_GR0Km9fshzLPYe2tFsaOUCJEP_VOh58DxnbQUPKDVKReEjmki', 'REFRESH', '2026-12-30 23:36:39.808796', 1, '2026-12-23 23:36:39.808953'),
(172, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUyNDczLCJleHAiOjE3OTg2NTcyNzN9.7TZjTUAL3LqMsMNDipNr9WivEV6CupgXHq65cVALy5eN4_rsH_FFo2xMh6D0sMK7', 'REFRESH', '2026-12-30 19:01:13.783335', 1, '2026-12-23 19:01:13.783501'),
(173, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDUzMjgyLCJleHAiOjE3OTg2NTgwODJ9.9vHoLeNoAmpNc7PLHkETDQGdmpQJV8cfY__QrynTSfWeYCXwkGLFAWmgUiCQRZW5', 'REFRESH', '2026-12-30 19:14:42.730151', 1, '2026-12-23 19:14:42.732474'),
(175, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDYzMTIwLCJleHAiOjE3OTg2Njc5MjB9.Zo_mxdWw-c3_4UPbHudkfpvG6oyRQFA1SH97ZFvOyd2yBKKXPrWJM1sHYbWfzR-Z', 'REFRESH', '2026-12-30 21:58:40.830954', 1, '2026-12-23 21:58:40.831185'),
(180, 1, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhZG1pbiIsInR5cGUiOiJSRUZSRVNIIiwiaWF0IjoxNzk4MDcwMjk2LCJleHAiOjE3OTg2NzUwOTZ9.qBSF-6aWkhz5Acn4YRlHgMMm6VXlBV2uG4YH1StGRcgY8elAZXH06-ci9LM-fdzS', 'REFRESH', '2026-12-30 23:58:16.677570', 1, '2026-12-23 23:58:16.677781'),
(181, 11, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcnJvdmE5MzEwMjZAZ21haWwuY29tIiwidHlwZSI6IlJFRlJFU0giLCJpYXQiOjE3OTgwNzAzNTQsImV4cCI6MTc5ODY3NTE1NH0.ZG1t0zFtTh0Xo4fYfnBtOzmLqlyB-mWthqF6hKLzNwqLkLowZ7tBj_PCwEDjjRQn', 'REFRESH', '2026-12-30 23:59:14.390753', 1, '2026-12-23 23:59:14.390964'),
(182, 11, 'eyJhbGciOiJIUzM4NCJ9.eyJzdWIiOiJhcnJvdmE5MzEwMjZAZ21haWwuY29tIiwidHlwZSI6IlJFRlJFU0giLCJpYXQiOjE3OTgxMjExMTcsImV4cCI6MTc5ODcyNTkxN30.osMrYuT_Rej0srej7O7AwniX7C6FSKA53s8Pp23rUQcmVuajI0Hy9ZMz45KcBCV8', 'REFRESH', '2026-12-31 14:05:17.448639', 0, '2026-12-24 14:05:17.453131');

INSERT INTO usuarios (`id`, `persona_id`, `rol_id`, `username`, `password_hash`, `ultimo_acceso`, `intentos_fallidos`, `bloqueado_hasta`, `requiere_cambio_pw`, `activo`, `deleted_at`, `created_at`, `updated_at`) VALUES
(11, 20, 3, 'arrova931026@gmail.com', '$2a$12$5xRumQGf.kCphr25qYiYLOc4nzewBd66EHpQn9BPuJOQTQefeiGnu', '2026-12-24 14:05:17.484306', 0, NULL, 0, 1, NULL, '2026-12-23 23:59:14.387965', '2026-12-24 14:05:17.417052'),
(4, 6, 3, 'armando.rojas17ce@cenidet.edu.mx', '$2a$12$OlgK/zSWgQXDNIAqStwV1.dwIKnCn9EBuskMvBlnR1kN9pun1Gqre', '2026-10-24 15:03:11.783859', 0, NULL, 0, 1, NULL, '2026-10-16 18:07:58.390612', '2026-10-24 15:03:11.763355'),
(5, 8, 2, 'agente', '$2a$10$.d0dMJpWlz/Pik4l7X7yGOwK6jvwT3JOCR3oeQmTKpNh7xSgO0Oy6', NULL, 0, NULL, 0, 0, '2026-10-20 19:11:14.542011', '2026-10-20 19:05:53.619223', '2026-10-20 19:11:14.538812'),
(1, 2, 1, 'admin', '$2a$12$Eu.Gfro3HMLH1CkNqlANXeRP4C4KxZgMHtwoCogN3LPJg2DSJjAiq', '2026-12-23 23:58:16.680058', 0, NULL, 0, 1, NULL, '2026-06-05 00:52:57.147547', '2026-12-23 23:58:16.229678');

ALTER TABLE auditoria AUTO_INCREMENT = 1;

ALTER TABLE beneficiarios AUTO_INCREMENT = 4;

ALTER TABLE catalogo_articulos AUTO_INCREMENT = 13;

ALTER TABLE categorias_articulo AUTO_INCREMENT = 61;

ALTER TABLE cobros_programados AUTO_INCREMENT = 697;

ALTER TABLE contratos AUTO_INCREMENT = 28;

CREATE SEQUENCE contratos_numero_seq START WITH 20 INCREMENT BY 1 NOCACHE;

ALTER TABLE detalle_servicio AUTO_INCREMENT = 1;

ALTER TABLE documentos AUTO_INCREMENT = 38;

ALTER TABLE empleados AUTO_INCREMENT = 1;

ALTER TABLE estados_contrato AUTO_INCREMENT = 31;

ALTER TABLE estados_pago AUTO_INCREMENT = 25;

ALTER TABLE metodos_pago AUTO_INCREMENT = 37;

ALTER TABLE notificaciones AUTO_INCREMENT = 2;

ALTER TABLE pagos AUTO_INCREMENT = 1;

ALTER TABLE parentescos AUTO_INCREMENT = 61;

ALTER TABLE personas AUTO_INCREMENT = 21;

ALTER TABLE planes_funerarios AUTO_INCREMENT = 9;

ALTER TABLE recibos AUTO_INCREMENT = 1;

ALTER TABLE roles AUTO_INCREMENT = 19;

ALTER TABLE servicios_funerarios AUTO_INCREMENT = 1;

ALTER TABLE sucursales AUTO_INCREMENT = 2;

ALTER TABLE tipos_documento AUTO_INCREMENT = 50;

ALTER TABLE tokens_sesion AUTO_INCREMENT = 183;

ALTER TABLE usuarios AUTO_INCREMENT = 12;

CREATE INDEX idx_auditoria_fecha ON auditoria (created_at DESC);

CREATE INDEX idx_auditoria_tabla ON auditoria (tabla, registro_id);

CREATE INDEX idx_auditoria_usuario ON auditoria (usuario_id);

CREATE INDEX idx_beneficiarios_contrato ON beneficiarios (contrato_id);

CREATE INDEX idx_cobros_contrato ON cobros_programados (contrato_id);

CREATE INDEX idx_cobros_fecha ON cobros_programados (fecha_programada, estado_id);

CREATE INDEX idx_contratos_estado ON contratos (estado_id);

CREATE INDEX idx_contratos_persona ON contratos (persona_id);

CREATE INDEX idx_ine_scan_approvals_expiration ON ine_scan_approvals (expires_at);

CREATE INDEX idx_notificaciones_usuario ON notificaciones (usuario_id, leida);

CREATE INDEX idx_pagos_cobro ON pagos (cobro_id);

CREATE INDEX idx_pagos_contrato ON pagos (contrato_id);

CREATE INDEX idx_personas_correo ON personas (correo);

CREATE INDEX idx_personas_curp ON personas (curp);

CREATE INDEX idx_personas_nombre ON personas (ap_paterno, ap_materno, nombre);

CREATE INDEX idx_servicios_contrato ON servicios_funerarios (contrato_id);

CREATE INDEX idx_tokens_usuario ON tokens_sesion (usuario_id);

CREATE INDEX idx_usuarios_persona ON usuarios (persona_id);

CREATE UNIQUE INDEX uq_notificaciones_referencia_externa ON notificaciones (referencia_externa);

ALTER TABLE auditoria ADD CONSTRAINT auditoria_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES usuarios(id);

ALTER TABLE beneficiarios ADD CONSTRAINT beneficiarios_contrato_id_fkey FOREIGN KEY (contrato_id) REFERENCES contratos(id) ON DELETE CASCADE;

ALTER TABLE beneficiarios ADD CONSTRAINT beneficiarios_parentesco_id_fkey FOREIGN KEY (parentesco_id) REFERENCES parentescos(id);

ALTER TABLE beneficiarios ADD CONSTRAINT beneficiarios_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id);

ALTER TABLE catalogo_articulos ADD CONSTRAINT catalogo_articulos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES categorias_articulo(id);

ALTER TABLE cobros_programados ADD CONSTRAINT cobros_programados_contrato_id_fkey FOREIGN KEY (contrato_id) REFERENCES contratos(id) ON DELETE CASCADE;

ALTER TABLE cobros_programados ADD CONSTRAINT cobros_programados_estado_id_fkey FOREIGN KEY (estado_id) REFERENCES estados_pago(id);

ALTER TABLE contratos ADD CONSTRAINT contratos_empleado_vendedor_id_fkey FOREIGN KEY (empleado_vendedor_id) REFERENCES empleados(id);

ALTER TABLE contratos ADD CONSTRAINT contratos_estado_id_fkey FOREIGN KEY (estado_id) REFERENCES estados_contrato(id);

ALTER TABLE contratos ADD CONSTRAINT contratos_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id);

ALTER TABLE contratos ADD CONSTRAINT contratos_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES planes_funerarios(id);

ALTER TABLE contratos ADD CONSTRAINT contratos_sucursal_id_fkey FOREIGN KEY (sucursal_id) REFERENCES sucursales(id);

ALTER TABLE detalle_servicio ADD CONSTRAINT detalle_servicio_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES catalogo_articulos(id);

ALTER TABLE detalle_servicio ADD CONSTRAINT detalle_servicio_servicio_id_fkey FOREIGN KEY (servicio_id) REFERENCES servicios_funerarios(id) ON DELETE CASCADE;

ALTER TABLE documentos ADD CONSTRAINT documentos_contrato_id_fkey FOREIGN KEY (contrato_id) REFERENCES contratos(id);

ALTER TABLE documentos ADD CONSTRAINT documentos_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id);

ALTER TABLE documentos ADD CONSTRAINT documentos_tipo_id_fkey FOREIGN KEY (tipo_id) REFERENCES tipos_documento(id);

ALTER TABLE empleados ADD CONSTRAINT empleados_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id);

ALTER TABLE empleados ADD CONSTRAINT empleados_sucursal_id_fkey FOREIGN KEY (sucursal_id) REFERENCES sucursales(id);

ALTER TABLE ine_scan_approvals ADD CONSTRAINT ine_scan_approvals_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

ALTER TABLE notificaciones ADD CONSTRAINT notificaciones_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE;

ALTER TABLE pagos ADD CONSTRAINT pagos_cobro_id_fkey FOREIGN KEY (cobro_id) REFERENCES cobros_programados(id);

ALTER TABLE pagos ADD CONSTRAINT pagos_contrato_id_fkey FOREIGN KEY (contrato_id) REFERENCES contratos(id);

ALTER TABLE pagos ADD CONSTRAINT pagos_metodo_id_fkey FOREIGN KEY (metodo_id) REFERENCES metodos_pago(id);

ALTER TABLE pagos ADD CONSTRAINT pagos_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES usuarios(id);

ALTER TABLE plan_articulos ADD CONSTRAINT plan_articulos_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES catalogo_articulos(id);

ALTER TABLE plan_articulos ADD CONSTRAINT plan_articulos_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES planes_funerarios(id);

ALTER TABLE recibos ADD CONSTRAINT recibos_pago_id_fkey FOREIGN KEY (pago_id) REFERENCES pagos(id);

ALTER TABLE servicios_funerarios ADD CONSTRAINT servicios_funerarios_beneficiario_id_fkey FOREIGN KEY (beneficiario_id) REFERENCES beneficiarios(id);

ALTER TABLE servicios_funerarios ADD CONSTRAINT servicios_funerarios_contrato_id_fkey FOREIGN KEY (contrato_id) REFERENCES contratos(id);

ALTER TABLE servicios_funerarios ADD CONSTRAINT servicios_funerarios_empleado_responsable_fkey FOREIGN KEY (empleado_responsable) REFERENCES empleados(id);

ALTER TABLE servicios_funerarios ADD CONSTRAINT servicios_funerarios_sucursal_id_fkey FOREIGN KEY (sucursal_id) REFERENCES sucursales(id);

ALTER TABLE tokens_sesion ADD CONSTRAINT tokens_sesion_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE;

ALTER TABLE usuarios ADD CONSTRAINT usuarios_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id);

ALTER TABLE usuarios ADD CONSTRAINT usuarios_rol_id_fkey FOREIGN KEY (rol_id) REFERENCES roles(id);

CREATE VIEW v_beneficiarios AS
 SELECT b.id AS beneficiario_id,
    b.contrato_id,
    c.numero_contrato,
    p.id AS persona_id,
    CONCAT_WS(' ', p.nombre, p.ap_paterno, p.ap_materno) AS nombre_completo,
    p.fecha_nacimiento,
    par.nombre AS parentesco,
    b.porcentaje_cobertura,
    b.es_titular,
    b.activo
   FROM (((beneficiarios b
     JOIN contratos c ON ((c.id = b.contrato_id)))
     JOIN personas p ON ((p.id = b.persona_id)))
     LEFT JOIN parentescos par ON ((par.id = b.parentesco_id)));

CREATE VIEW v_cobros_pendientes AS
 SELECT cp.id AS cobro_id,
    cp.contrato_id,
    c.numero_contrato,
    CONCAT_WS(' ', p.nombre, p.ap_paterno, p.ap_materno) AS titular,
    p.telefono,
    p.correo,
    cp.numero_mensualidad,
    cp.fecha_programada,
    cp.fecha_limite,
    cp.monto,
    ep.clave AS estado_clave,
    ep.nombre AS estado
   FROM (((cobros_programados cp
     JOIN contratos c ON ((c.id = cp.contrato_id)))
     JOIN personas p ON ((p.id = c.persona_id)))
     JOIN estados_pago ep ON ((ep.id = cp.estado_id)))
  WHERE (((ep.clave) IN ('PENDIENTE', 'VENCIDO')) AND (c.activo = true))
  ORDER BY cp.fecha_programada;

CREATE VIEW v_contratos_resumen AS
 SELECT c.id AS contrato_id,
    c.numero_contrato,
    p.id AS titular_id,
    CONCAT_WS(' ', p.nombre, p.ap_paterno, p.ap_materno) AS titular_nombre_completo,
    pf.nombre AS plan_nombre,
    pf.duracion_meses,
    c.fecha_inicio,
    c.fecha_vencimiento,
    c.mensualidad_pactada,
    c.precio_contratado,
    ec.nombre AS estado,
    ec.clave AS estado_clave,
    ( SELECT count(*) AS count
           FROM cobros_programados cp
          WHERE ((cp.contrato_id = c.id) AND (cp.estado_id = ( SELECT estados_pago.id
                   FROM estados_pago
                  WHERE ((estados_pago.clave) = 'PAGADO'))))) AS mensualidades_pagadas,
    pf.duracion_meses AS total_mensualidades,
    round((((( SELECT count(*) AS count
           FROM cobros_programados cp
          WHERE ((cp.contrato_id = c.id) AND (cp.estado_id = ( SELECT estados_pago.id
                   FROM estados_pago
                  WHERE ((estados_pago.clave) = 'PAGADO')))))) * 100.0) / (NULLIF(pf.duracion_meses, 0))), 2) AS porcentaje_completado,
    ( SELECT cp.fecha_programada
           FROM (cobros_programados cp
             JOIN estados_pago ep ON ((ep.id = cp.estado_id)))
          WHERE ((cp.contrato_id = c.id) AND ((ep.clave) IN ('PENDIENTE', 'VENCIDO')))
          ORDER BY cp.fecha_programada
         LIMIT 1) AS proxima_fecha_cobro,
    ( SELECT cp.monto
           FROM (cobros_programados cp
             JOIN estados_pago ep ON ((ep.id = cp.estado_id)))
          WHERE ((cp.contrato_id = c.id) AND ((ep.clave) IN ('PENDIENTE', 'VENCIDO')))
          ORDER BY cp.fecha_programada
         LIMIT 1) AS proximo_monto_cobro,
    COALESCE(( SELECT sum(cp.monto) AS sum
           FROM (cobros_programados cp
             JOIN estados_pago ep ON ((ep.id = cp.estado_id)))
          WHERE ((cp.contrato_id = c.id) AND ((ep.clave) = 'VENCIDO'))), (0)) AS saldo_vencido
   FROM (((contratos c
     JOIN personas p ON ((p.id = c.persona_id)))
     JOIN planes_funerarios pf ON ((pf.id = c.plan_id)))
     JOIN estados_contrato ec ON ((ec.id = c.estado_id)))
  WHERE (c.activo = true);

CREATE VIEW v_historial_pagos AS
 SELECT pg.id AS pago_id,
    pg.contrato_id,
    c.numero_contrato,
    cp.numero_mensualidad,
    cp.fecha_programada,
    pg.fecha_pago,
    pg.monto_pagado,
    mp.nombre AS metodo_pago,
    pg.referencia_externa,
    r.folio_recibo,
    r.ruta_pdf AS recibo_pdf
   FROM ((((pagos pg
     JOIN contratos c ON ((c.id = pg.contrato_id)))
     JOIN metodos_pago mp ON ((mp.id = pg.metodo_id)))
     LEFT JOIN cobros_programados cp ON ((cp.id = pg.cobro_id)))
     LEFT JOIN recibos r ON ((r.pago_id = pg.id)))
  ORDER BY pg.fecha_pago DESC;

CREATE TRIGGER trg_beneficiarios_updated_at BEFORE UPDATE ON beneficiarios FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_catalogo_articulos_updated_at BEFORE UPDATE ON catalogo_articulos FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_categorias_articulo_updated_at BEFORE UPDATE ON categorias_articulo FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_cobros_programados_updated_at BEFORE UPDATE ON cobros_programados FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_contratos_updated_at BEFORE UPDATE ON contratos FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_documentos_updated_at BEFORE UPDATE ON documentos FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_empleados_updated_at BEFORE UPDATE ON empleados FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_estados_contrato_updated_at BEFORE UPDATE ON estados_contrato FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_estados_pago_updated_at BEFORE UPDATE ON estados_pago FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_metodos_pago_updated_at BEFORE UPDATE ON metodos_pago FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_pagos_updated_at BEFORE UPDATE ON pagos FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_parentescos_updated_at BEFORE UPDATE ON parentescos FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_personas_updated_at BEFORE UPDATE ON personas FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_planes_funerarios_updated_at BEFORE UPDATE ON planes_funerarios FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_roles_updated_at BEFORE UPDATE ON roles FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_servicios_funerarios_updated_at BEFORE UPDATE ON servicios_funerarios FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_sucursales_updated_at BEFORE UPDATE ON sucursales FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_tipos_documento_updated_at BEFORE UPDATE ON tipos_documento FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

CREATE TRIGGER trg_usuarios_updated_at BEFORE UPDATE ON usuarios FOR EACH ROW SET NEW.updated_at = CURRENT_TIMESTAMP(6);

DELIMITER $$
CREATE TRIGGER planes_defaults_mutualista_mascotas_insert BEFORE INSERT ON planes_funerarios FOR EACH ROW
BEGIN
 IF NEW.tipo_plan = 'MUTUALISTA_MASCOTAS' THEN

        SET NEW.aportacion_diaria = 1.00;
        SET NEW.precio_total = 365.00;
        SET NEW.mensualidad = 30.42;
        SET NEW.duracion_meses = 12;
        SET NEW.numero_beneficiarios = 0;
        SET NEW.porcentaje_extra_mascota = 0;
        SET NEW.condiciones = 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.';
     END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER planes_defaults_mutualista_mascotas_update BEFORE UPDATE ON planes_funerarios FOR EACH ROW
BEGIN
 IF NEW.tipo_plan = 'MUTUALISTA_MASCOTAS' THEN

        SET NEW.aportacion_diaria = 1.00;
        SET NEW.precio_total = 365.00;
        SET NEW.mensualidad = 30.42;
        SET NEW.duracion_meses = 12;
        SET NEW.numero_beneficiarios = 0;
        SET NEW.porcentaje_extra_mascota = 0;
        SET NEW.condiciones = 'Aportacion diaria de $1.00 durante un ano, equivalente a $365.00 anuales. Incluye recoleccion dentro de cobertura, traslado, cremacion, urna basica y entrega de cenizas dentro de cobertura. El servicio anticipado requiere liquidar las aportaciones pendientes hasta completar $365.00. El incumplimiento de las aportaciones puede suspender el servicio hasta regularizarlo. No incluye urnas especiales o personalizadas, ceremonias, velacion ni traslados fuera de cobertura. Pagos mediante deposito bancario, establecimientos autorizados, transferencia u otros medios autorizados por la empresa.';
     END IF;
END$$
DELIMITER ;

CREATE FUNCTION immutable_unaccent(input_text LONGTEXT) RETURNS LONGTEXT DETERMINISTIC NO SQL RETURN LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(input_text, 'Á', 'A'), 'À', 'A'), 'Ä', 'A'), 'Â', 'A'), 'á', 'a'), 'à', 'a'), 'ä', 'a'), 'â', 'a'), 'É', 'E'), 'È', 'E'), 'Ë', 'E'), 'Ê', 'E'), 'é', 'e'), 'è', 'e'), 'ë', 'e'), 'ê', 'e'), 'Í', 'I'), 'Ì', 'I'), 'Ï', 'I'), 'Î', 'I'), 'í', 'i'), 'ì', 'i'), 'ï', 'i'), 'î', 'i'), 'Ó', 'O'), 'Ò', 'O'), 'Ö', 'O'), 'Ô', 'O'), 'ó', 'o'), 'ò', 'o'), 'ö', 'o'), 'ô', 'o'), 'Ú', 'U'), 'Ù', 'U'), 'Ü', 'U'), 'Û', 'U'), 'ú', 'u'), 'ù', 'u'), 'ü', 'u'), 'û', 'u'), 'Ñ', 'N'), 'ñ', 'n'), 'Ç', 'C'), 'ç', 'c'));

SET time_zone = @old_time_zone;

SET sql_mode = @old_sql_mode;
