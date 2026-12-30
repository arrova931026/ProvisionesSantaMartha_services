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
                        DELETE FROM notificaciones
                        WHERE usuario_id = :usuarioId
                            AND tipo IN ('PAGO_PROXIMO', 'PAGO_VENCIDO')
                            AND NOT EXISTS (
                                    SELECT 1
                                    FROM usuarios u
                                    JOIN contratos c ON c.persona_id = u.persona_id
                                    JOIN estados_contrato ec ON ec.id = c.estado_id
                                    JOIN cobros_programados cp ON cp.contrato_id = c.id
                                    WHERE u.id = usuario_id
                                        AND c.activo = TRUE
                                        AND c.deleted_at IS NULL
                                        AND ec.clave = 'VIGENTE'
                                        AND referencia_externa IN (
                                                CONCAT('cobro-', cp.id, '-proximo'),
                                                CONCAT('cobro-', cp.id, '-vencido')
                                        )
                            )
                        """, nativeQuery = true)
        int eliminarAvisosPagoSinContratoVigente(@Param("usuarioId") Long usuarioId);

        @Modifying
        @Transactional
        @Query(value = """
                        DELETE FROM notificaciones
                        WHERE tipo IN ('PAGO_PROXIMO', 'PAGO_VENCIDO')
                            AND referencia_externa LIKE CONCAT('cobro-', :contratoId, '-%')
                        """, nativeQuery = true)
        int eliminarAvisosPagoPorContrato(@Param("contratoId") Long contratoId);

    @Modifying
    @Query("UPDATE Notificacion n SET n.leida = true WHERE n.usuario.id = :usuarioId AND n.leida = false")
    int marcarTodasLeidas(@Param("usuarioId") Long usuarioId);
}
