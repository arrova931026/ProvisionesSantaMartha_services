package com.shsm.api.repository;

import com.shsm.api.entity.IneScanApproval;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

public interface IneScanApprovalRepository extends JpaRepository<IneScanApproval, String> {

    @Modifying
    @Transactional
    @Query(value = """
            UPDATE funeraria.ine_scan_approvals
            SET consumed_at = :now
            WHERE token_hash = :tokenHash
              AND persona_id = :personaId
              AND image_sha256 = :imageSha256
              AND consumed_at IS NULL
              AND expires_at > :now
            """, nativeQuery = true)
    int consumeIfValid(@Param("tokenHash") String tokenHash,
                       @Param("personaId") Long personaId,
                       @Param("imageSha256") String imageSha256,
                       @Param("now") Instant now);

    @Modifying
    @Transactional
    @Query(value = "DELETE FROM funeraria.ine_scan_approvals WHERE expires_at <= :now OR consumed_at IS NOT NULL",
            nativeQuery = true)
    int deleteExpiredOrConsumed(@Param("now") Instant now);
}