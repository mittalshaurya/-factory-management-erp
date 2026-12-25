-- Quality-owned per-box finished-goods inspection and Warehouse disposition command.
-- The Warehouse box/batch identifiers are scalar references by design: Quality owns
-- inspection history; Warehouse owns box state and stock ledger entries.

INSERT INTO permissions (code, description) VALUES
    ('quality:finished-box:inspect', 'Inspect individually identified finished boxes and record Quality disposition')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'quality:finished-box:inspect'),
       ('QUALITY_INSPECTOR', 'quality:finished-box:inspect')
ON CONFLICT DO NOTHING;

CREATE TABLE quality_finished_box_inspections (
    id UUID PRIMARY KEY,
    idempotency_key VARCHAR(120) NOT NULL UNIQUE,
    warehouse_finished_box_id UUID NOT NULL,
    box_code VARCHAR(80) NOT NULL,
    warehouse_batch_id UUID NOT NULL,
    batch_reference VARCHAR(80) NOT NULL,
    production_job_card_reference VARCHAR(120) NOT NULL,
    item_id UUID NOT NULL,
    item_code VARCHAR(64) NOT NULL,
    item_name VARCHAR(180) NOT NULL,
    warehouse_location_id UUID NOT NULL,
    location_code VARCHAR(40) NOT NULL,
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    inspected_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    disposition VARCHAR(16) NOT NULL
        CHECK (disposition IN ('APPROVED', 'HELD', 'REJECTED')),
    inspection_notes VARCHAR(2000) NOT NULL CHECK (length(btrim(inspection_notes)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- A box may be re-inspected after HOLD. Keep every decision as an immutable
-- historical row; Warehouse prevents re-disposition after APPROVED/REJECTED.
CREATE INDEX ix_quality_finished_box_inspections_box_time
    ON quality_finished_box_inspections (warehouse_finished_box_id, inspected_at DESC);
CREATE INDEX ix_quality_finished_box_inspections_batch_time
    ON quality_finished_box_inspections (warehouse_batch_id, inspected_at DESC);
CREATE INDEX ix_quality_finished_box_inspections_inspector_time
    ON quality_finished_box_inspections (inspector_account_id, inspected_at DESC);
