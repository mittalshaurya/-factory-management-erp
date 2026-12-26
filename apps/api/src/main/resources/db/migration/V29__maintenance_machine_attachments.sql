-- Machine attachment metadata only. Binary objects remain on factory-local encrypted storage.
-- V29 is additive; it does not create or expose a file-serving subsystem.

-- The composite FK below ensures an optional breakdown belongs to the same machine.
-- id is already a primary key; this minimal composite unique key is required by PostgreSQL.
ALTER TABLE maintenance_breakdowns
    ADD CONSTRAINT uq_maintenance_breakdowns_id_machine UNIQUE (id, machine_id);

CREATE TABLE maintenance_machine_attachments (
    id UUID PRIMARY KEY,
    machine_id UUID NOT NULL
        REFERENCES master_machines(id) ON DELETE RESTRICT,
    breakdown_id UUID,
    storage_object_key VARCHAR(200) NOT NULL,
    original_filename VARCHAR(255) NOT NULL,
    detected_media_type VARCHAR(160) NOT NULL,
    size_bytes BIGINT NOT NULL,
    sha256_checksum CHAR(64) NOT NULL,
    uploader_account_id UUID NOT NULL
        REFERENCES user_accounts(id) ON DELETE RESTRICT,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    encryption_key_version VARCHAR(80) NOT NULL,
    archived_at TIMESTAMPTZ,
    archived_by_account_id UUID
        REFERENCES user_accounts(id) ON DELETE RESTRICT,

    CONSTRAINT uq_maintenance_machine_attachment_storage_key
        UNIQUE (storage_object_key),
    CONSTRAINT fk_maintenance_attachment_breakdown_machine
        FOREIGN KEY (breakdown_id, machine_id)
        REFERENCES maintenance_breakdowns(id, machine_id) ON DELETE RESTRICT,
    CONSTRAINT ck_maintenance_attachment_size
        CHECK (size_bytes > 0),
    CONSTRAINT ck_maintenance_attachment_checksum
        CHECK (sha256_checksum ~ '^[0-9a-fA-F]{64}$'),
    CONSTRAINT ck_maintenance_attachment_filename
        CHECK (length(btrim(original_filename)) > 0),
    CONSTRAINT ck_maintenance_attachment_media_type
        CHECK (length(btrim(detected_media_type)) > 0),
    CONSTRAINT ck_maintenance_attachment_storage_key
        CHECK (length(btrim(storage_object_key)) > 0),
    CONSTRAINT ck_maintenance_attachment_encryption_version
        CHECK (length(btrim(encryption_key_version)) > 0),
    CONSTRAINT ck_maintenance_attachment_archive_actor
        CHECK ((archived_at IS NULL AND archived_by_account_id IS NULL)
            OR (archived_at IS NOT NULL AND archived_by_account_id IS NOT NULL))
);

CREATE INDEX ix_maintenance_machine_attachments_machine_uploaded
    ON maintenance_machine_attachments (machine_id, uploaded_at DESC, id DESC);
CREATE INDEX ix_maintenance_machine_attachments_breakdown
    ON maintenance_machine_attachments (breakdown_id)
    WHERE breakdown_id IS NOT NULL;
CREATE INDEX ix_maintenance_machine_attachments_uploader
    ON maintenance_machine_attachments (uploader_account_id, uploaded_at DESC);
