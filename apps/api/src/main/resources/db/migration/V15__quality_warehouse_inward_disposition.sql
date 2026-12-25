-- Quality-owned inward inspections and Warehouse-owned stock disposition.
-- The external Warehouse inward identifiers are intentionally scalar references:
-- Quality does not own Warehouse persistence or create cross-module foreign keys.

INSERT INTO permissions (code, description) VALUES
    ('quality:inward:inspect', 'Record Quality inspection and disposition for Warehouse inwards')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'quality:inward:inspect'),
       ('QUALITY_INSPECTOR', 'quality:inward:inspect')
ON CONFLICT DO NOTHING;

CREATE TABLE quality_inward_inspections (
    id UUID PRIMARY KEY,
    warehouse_inward_id UUID NOT NULL UNIQUE,
    goods_receipt_line_id UUID NOT NULL,
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    inspected_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    disposition VARCHAR(16) NOT NULL
        CHECK (disposition IN ('ACCEPT', 'HOLD', 'REJECT')),
    accepted_quantity NUMERIC(20,6) NOT NULL DEFAULT 0
        CHECK (accepted_quantity >= 0),
    checked_quantity NUMERIC(20,6) NOT NULL CHECK (checked_quantity > 0),
    checked_unit_id UUID NOT NULL,
    inspection_notes TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_quality_inward_accepted_quantity CHECK (
        accepted_quantity <= checked_quantity
        AND ((disposition = 'ACCEPT' AND accepted_quantity > 0)
          OR (disposition IN ('HOLD', 'REJECT') AND accepted_quantity = 0))
    )
);

CREATE INDEX ix_quality_inward_inspections_time
    ON quality_inward_inspections (inspected_at DESC);
CREATE INDEX ix_quality_inward_inspections_inspector
    ON quality_inward_inspections (inspector_account_id, inspected_at DESC);
CREATE INDEX ix_quality_inward_inspections_receipt_line
    ON quality_inward_inspections (goods_receipt_line_id);
