package com.shsm.api.repository;

import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.ArrayList;
import java.util.List;

@Repository
@RequiredArgsConstructor
public class EliminacionUsuarioRepository {
    private final NamedParameterJdbcTemplate jdbc;

    public List<String> rutasRelacionadas(Long personaId) {
        var params = new MapSqlParameterSource("personaId", personaId);
        List<String> rutas = new ArrayList<>(jdbc.queryForList("""
                SELECT ruta_almacenamiento FROM funeraria.documentos
                WHERE persona_id = :personaId OR contrato_id IN
                    (SELECT id FROM funeraria.contratos WHERE persona_id = :personaId)
                """, params, String.class));
        rutas.addAll(jdbc.queryForList("""
                SELECT mascota_foto_url FROM funeraria.beneficiarios
                WHERE mascota_foto_url LIKE CONCAT('/docs/', contrato_id, '/beneficiarios/mascota-%')
                    AND (persona_id = :personaId OR contrato_id IN
                    (SELECT id FROM funeraria.contratos WHERE persona_id = :personaId))
                """, params, String.class));
        rutas.addAll(jdbc.queryForList("""
                SELECT r.ruta_pdf FROM funeraria.recibos r
                JOIN funeraria.pagos p ON p.id = r.pago_id
                JOIN funeraria.contratos c ON c.id = p.contrato_id
                WHERE c.persona_id = :personaId AND r.ruta_pdf IS NOT NULL
                """, params, String.class));
        return rutas;
    }

    public void eliminarDependencias(Long usuarioId, Long personaId) {
        var params = new MapSqlParameterSource("usuarioId", usuarioId).addValue("personaId", personaId);
        String contratos = "SELECT id FROM funeraria.contratos WHERE persona_id = :personaId";
        String beneficiarios = "SELECT id FROM funeraria.beneficiarios WHERE persona_id = :personaId OR contrato_id IN (" + contratos + ")";
        String servicios = "SELECT id FROM funeraria.servicios_funerarios WHERE contrato_id IN (" + contratos + ") OR beneficiario_id IN (" + beneficiarios + ")";
        String pagos = "SELECT id FROM funeraria.pagos WHERE contrato_id IN (" + contratos + ")";
        String cobros = "SELECT id FROM funeraria.cobros_programados WHERE contrato_id IN (" + contratos + ")";
        String documentos = "SELECT id FROM funeraria.documentos WHERE persona_id = :personaId OR contrato_id IN (" + contratos + ")";
        String empleados = "SELECT id FROM funeraria.empleados WHERE persona_id = :personaId";
        String recibos = "SELECT id FROM funeraria.recibos WHERE pago_id IN (" + pagos + ")";
        String detalles = "SELECT id FROM funeraria.detalle_servicio WHERE servicio_id IN (" + servicios + ")";
        String notificaciones = "SELECT n.id FROM funeraria.notificaciones n WHERE n.usuario_id = :usuarioId OR "
            + "(n.tipo IN ('PAGO_PROXIMO', 'PAGO_VENCIDO') AND EXISTS (SELECT 1 FROM funeraria.cobros_programados cp "
            + "WHERE cp.id IN (" + cobros + ") AND n.referencia_externa IN "
            + "(CONCAT('cobro-', cp.id, '-proximo'), CONCAT('cobro-', cp.id, '-vencido'))))";

        jdbc.update("DELETE FROM funeraria.auditoria WHERE usuario_id = :usuarioId"
                    + " OR (LOWER(tabla) = 'usuarios' AND registro_id = :usuarioId)"
                    + " OR (LOWER(tabla) = 'personas' AND registro_id = :personaId)"
                    + " OR (LOWER(tabla) = 'contratos' AND registro_id IN (" + contratos + "))"
                    + " OR (LOWER(tabla) = 'beneficiarios' AND registro_id IN (" + beneficiarios + "))"
                    + " OR (LOWER(tabla) = 'servicios_funerarios' AND registro_id IN (" + servicios + "))"
                    + " OR (LOWER(tabla) = 'pagos' AND registro_id IN (" + pagos + "))"
                    + " OR (LOWER(tabla) = 'cobros_programados' AND registro_id IN (" + cobros + "))"
                    + " OR (LOWER(tabla) = 'documentos' AND registro_id IN (" + documentos + "))"
                    + " OR (LOWER(tabla) = 'empleados' AND registro_id IN (" + empleados + "))"
                    + " OR (LOWER(tabla) = 'recibos' AND registro_id IN (" + recibos + "))"
                    + " OR (LOWER(tabla) = 'detalle_servicio' AND registro_id IN (" + detalles + "))"
                    + " OR (LOWER(tabla) = 'tokens_sesion' AND registro_id IN (SELECT id FROM funeraria.tokens_sesion WHERE usuario_id = :usuarioId))"
                    + " OR (LOWER(tabla) = 'notificaciones' AND registro_id IN (" + notificaciones + "))", params);
            jdbc.update("DELETE FROM funeraria.notificaciones WHERE id IN (" + notificaciones + ")", params);
        jdbc.update("DELETE FROM funeraria.detalle_servicio WHERE servicio_id IN (" + servicios + ")", params);
        jdbc.update("DELETE FROM funeraria.servicios_funerarios WHERE id IN (" + servicios + ")", params);
        jdbc.update("UPDATE funeraria.servicios_funerarios SET empleado_responsable = NULL WHERE empleado_responsable IN (" + empleados + ")", params);
        jdbc.update("DELETE FROM funeraria.recibos WHERE pago_id IN (" + pagos + ")", params);
        jdbc.update("UPDATE funeraria.pagos SET cobro_id = NULL WHERE cobro_id IN (" + cobros + ") AND contrato_id NOT IN (" + contratos + ")", params);
        jdbc.update("DELETE FROM funeraria.pagos WHERE id IN (" + pagos + ")", params);
        jdbc.update("UPDATE funeraria.pagos SET registrado_por = NULL WHERE registrado_por = :usuarioId", params);
        jdbc.update("DELETE FROM funeraria.documentos WHERE id IN (" + documentos + ")", params);
        jdbc.update("DELETE FROM funeraria.beneficiarios WHERE id IN (" + beneficiarios + ")", params);
        jdbc.update("DELETE FROM funeraria.cobros_programados WHERE id IN (" + cobros + ")", params);
        jdbc.update("UPDATE funeraria.contratos SET empleado_vendedor_id = NULL WHERE empleado_vendedor_id IN (" + empleados + ")", params);
        jdbc.update("DELETE FROM funeraria.contratos WHERE id IN (" + contratos + ")", params);
        jdbc.update("DELETE FROM funeraria.empleados WHERE id IN (" + empleados + ")", params);
        jdbc.update("DELETE FROM funeraria.tokens_sesion WHERE usuario_id = :usuarioId", params);
    }

    public boolean rutaEnUso(String ruta) {
        var params = new MapSqlParameterSource("ruta", ruta);
        Integer cantidad = jdbc.queryForObject("""
                SELECT (SELECT COUNT(*) FROM funeraria.documentos WHERE ruta_almacenamiento = :ruta)
                     + (SELECT COUNT(*) FROM funeraria.beneficiarios WHERE mascota_foto_url = :ruta)
                     + (SELECT COUNT(*) FROM funeraria.recibos WHERE ruta_pdf = :ruta)
                """, params, Integer.class);
        return cantidad != null && cantidad > 0;
    }

    public boolean fotoEnUso(String ruta, Long personaId) {
        Integer cantidad = jdbc.queryForObject("SELECT COUNT(*) FROM funeraria.personas WHERE foto_url = :ruta AND id <> :personaId",
                new MapSqlParameterSource("ruta", ruta).addValue("personaId", personaId), Integer.class);
        return cantidad != null && cantidad > 0;
    }
}