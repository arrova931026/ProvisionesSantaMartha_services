package com.shsm.api.repository;

import com.shsm.api.entity.Notificacion;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.transaction.annotation.Transactional;

public interface NotificacionRepository extends JpaRepository<Notificacion, Long> {

    Page<Notificacion> findByUsuarioIdOrderByCreatedAtDesc(Long usuarioId, Pageable pageable);

    java.util.Optional<Notificacion> findByReferenciaExterna(String referenciaExterna);

    long countByUsuarioIdAndLeidaFalse(Long usuarioId);

        @Modifying
        @Transactional
        @Query(value = """
                        DELETE FROM funeraria.notificaciones n
                        WHERE n.usuario_id = :usuarioId
                            AND n.tipo IN ('PAGO_PROXIMO', 'PAGO_VENCIDO')
                            AND NOT EXISTS (
                                    SELECT 1
                                    FROM funeraria.usuarios u
                                    JOIN funeraria.contratos c ON c.persona_id = u.persona_id
                                    JOIN funeraria.estados_contrato ec ON ec.id = c.estado_id
                                    JOIN funeraria.cobros_programados cp ON cp.contrato_id = c.id
                                    WHERE u.id = n.usuario_id
                                        AND c.activo = TRUE
                                        AND c.deleted_at IS NULL
                                        AND ec.clave = 'VIGENTE'
                                        AND n.referencia_externa IN (
                                                CONCAT('cobro-', cp.id, '-proximo'),
                                                CONCAT('cobro-', cp.id, '-vencido')
                                        )
                            )
                        """, nativeQuery = true)
        int eliminarAvisosPagoSinContratoVigente(@Param("usuarioId") Long usuarioId);

        @Modifying
        @Transactional
        @Query(value = """
                        DELETE FROM funeraria.notificaciones
                        WHERE tipo IN ('PAGO_PROXIMO', 'PAGO_VENCIDO')
                            AND referencia_externa LIKE CONCAT('cobro-', :contratoId, '-%')
                        """, nativeQuery = true)
        int eliminarAvisosPagoPorContrato(@Param("contratoId") Long contratoId);

    @Modifying
    @Query("UPDATE Notificacion n SET n.leida = true WHERE n.usuario.id = :usuarioId AND n.leida = false")
    int marcarTodasLeidas(@Param("usuarioId") Long usuarioId);
}
