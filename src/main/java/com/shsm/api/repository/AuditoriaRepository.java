package com.shsm.api.repository;

import com.shsm.api.entity.Auditoria;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AuditoriaRepository extends JpaRepository<Auditoria, Long> {
    Page<Auditoria> findByTablaAndRegistroId(String tabla, Long registroId, Pageable pageable);
    Page<Auditoria> findByUsuarioId(Long usuarioId, Pageable pageable);

    @Modifying
    @Query("UPDATE Auditoria a SET a.usuario = null WHERE a.usuario.id = :usuarioId")
    int desvincularUsuario(@Param("usuarioId") Long usuarioId);
}
