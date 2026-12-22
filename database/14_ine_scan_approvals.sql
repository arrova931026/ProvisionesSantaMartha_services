CREATE TABLE IF NOT EXISTS funeraria.ine_scan_approvals (
    token_hash   VARCHAR(64) PRIMARY KEY,
    persona_id   BIGINT NOT NULL REFERENCES funeraria.personas(id) ON DELETE CASCADE,
    image_sha256 VARCHAR(64) NOT NULL,
    expires_at   TIMESTAMPTZ NOT NULL,
    consumed_at  TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ine_scan_approvals_expiration
    ON funeraria.ine_scan_approvals (expires_at);