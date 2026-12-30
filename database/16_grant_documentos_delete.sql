-- Permisos necesarios por EliminacionUsuarioRepository para recopilar y borrar
-- los documentos asociados antes de eliminar al cliente.
-- Ejecutar como usuario administrativo de MariaDB.

GRANT SELECT, DELETE ON funeraria.documentos
    TO 'socied33_previfam'@'201.97.110.126';

FLUSH PRIVILEGES;
