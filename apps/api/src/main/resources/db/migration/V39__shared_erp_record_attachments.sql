CREATE TABLE erp_record_attachments (
 id UUID PRIMARY KEY,
 module_code VARCHAR(24) NOT NULL CHECK(module_code IN ('PURCHASES','QUALITY','WAREHOUSE','MAINTENANCE','DISPATCH','SALES','PRODUCTION')),
 record_type VARCHAR(64) NOT NULL,
 record_id UUID NOT NULL,
 storage_object_key UUID NOT NULL UNIQUE,
 original_filename VARCHAR(255) NOT NULL,
 detected_media_type VARCHAR(64) NOT NULL CHECK(detected_media_type IN ('image/jpeg','image/png','application/pdf')),
 size_bytes BIGINT NOT NULL CHECK(size_bytes>0),
 sha256_checksum CHAR(64) NOT NULL,
 encryption_key_version VARCHAR(40) NOT NULL,
 uploaded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 uploaded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
 archived_at TIMESTAMPTZ,
 archived_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
 CHECK((archived_at IS NULL AND archived_by IS NULL) OR (archived_at IS NOT NULL AND archived_by IS NOT NULL))
);
CREATE INDEX ix_erp_record_attachments_owner ON erp_record_attachments(module_code,record_type,record_id,uploaded_at DESC);
CREATE INDEX ix_erp_record_attachments_active ON erp_record_attachments(module_code,record_type,record_id) WHERE archived_at IS NULL;
INSERT INTO permissions(code,description) VALUES ('attachments:key:rotate','Rotate encryption keys for shared ERP record attachments') ON CONFLICT (code) DO NOTHING;
INSERT INTO role_permissions(role_code,permission_code) VALUES ('ADMIN','attachments:key:rotate') ON CONFLICT DO NOTHING;
SELECT erp_sync_register_table('public.erp_record_attachments'::regclass);
COMMENT ON TABLE erp_record_attachments IS 'Encrypted external-file metadata for cross-module ERP records. Record IDs are scalar owner references; binary objects are stored encrypted outside PostgreSQL.';
