-- Production Management schema. Additive; no Employee/User or other module tables are altered.
CREATE TABLE production_job_cards (
    id UUID PRIMARY KEY,
    job_card_number VARCHAR(40) NOT NULL UNIQUE,
    sales_order_reference VARCHAR(80) NOT NULL,
    specification_version VARCHAR(80) NOT NULL,
    specification_snapshot TEXT NOT NULL,
    planned_quantity NUMERIC(14,3) NOT NULL CHECK (planned_quantity > 0),
    quantity_unit VARCHAR(20) NOT NULL,
    material_ready BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(24) NOT NULL DEFAULT 'PLANNED'
        CHECK (status IN ('PLANNED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE INDEX ix_production_job_order ON production_job_cards(sales_order_reference);
CREATE INDEX ix_production_job_status ON production_job_cards(status, created_at DESC);

CREATE TABLE production_corrugated_wip (
    job_card_id UUID PRIMARY KEY REFERENCES production_job_cards(id),
    available_quantity NUMERIC(14,3) NOT NULL DEFAULT 0 CHECK (available_quantity >= 0),
    quantity_unit VARCHAR(20) NOT NULL,
    version BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE production_corrugated_wip_movements (
    id UUID PRIMARY KEY,
    job_card_id UUID NOT NULL REFERENCES production_job_cards(id),
    movement_type VARCHAR(24) NOT NULL CHECK (movement_type IN ('CORRUGATION_RECEIPT','PRINTING_SLOTTING_ISSUE','REVERSAL','ADJUSTMENT')),
    quantity NUMERIC(14,3) NOT NULL CHECK (quantity > 0),
    unit VARCHAR(20) NOT NULL,
    operation_reference VARCHAR(80),
    reason VARCHAR(500) NOT NULL,
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_production_wip_job_time ON production_corrugated_wip_movements(job_card_id, occurred_at DESC);

CREATE TABLE production_stage_records (
    id UUID PRIMARY KEY,
    job_card_id UUID NOT NULL REFERENCES production_job_cards(id),
    stage VARCHAR(32) NOT NULL CHECK (stage IN ('CORRUGATION','PRINTING_SLOTTING','PASTING_GLUING','BUNDLING')),
    operation_date DATE NOT NULL,
    machine_reference VARCHAR(80),
    shift_reference VARCHAR(80),
    operator_account_id UUID NOT NULL REFERENCES user_accounts(id),
    input_quantity NUMERIC(14,3) NOT NULL CHECK (input_quantity >= 0),
    output_quantity NUMERIC(14,3) NOT NULL CHECK (output_quantity >= 0),
    wastage_quantity NUMERIC(14,3) NOT NULL CHECK (wastage_quantity >= 0),
    unit VARCHAR(20) NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (input_quantity = output_quantity + wastage_quantity)
);
CREATE INDEX ix_production_stage_job_date ON production_stage_records(job_card_id, operation_date, stage);

CREATE TABLE production_bundles (
    id UUID PRIMARY KEY,
    job_card_id UUID NOT NULL REFERENCES production_job_cards(id),
    bundle_count INTEGER NOT NULL CHECK (bundle_count > 0),
    boxes_per_bundle INTEGER NOT NULL DEFAULT 25 CHECK (boxes_per_bundle = 25),
    total_boxes INTEGER NOT NULL CHECK (total_boxes = bundle_count * 25),
    bundled_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    recorded_by UUID NOT NULL REFERENCES user_accounts(id)
);

CREATE TABLE production_rework_records (
    id UUID PRIMARY KEY,
    job_card_id UUID NOT NULL REFERENCES production_job_cards(id),
    defect_reference VARCHAR(80) NOT NULL,
    quality_hold_reference VARCHAR(80),
    affected_quantity NUMERIC(14,3) NOT NULL CHECK (affected_quantity > 0),
    unit VARCHAR(20) NOT NULL,
    pass_number INTEGER NOT NULL CHECK (pass_number > 0),
    quality_disposition_reference VARCHAR(80),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO permissions(code, description) VALUES
('production:read', 'View Production job cards and records'),
('production:job-cards:manage', 'Create and manage Production job cards'),
('production:stage:record', 'Record Production stage output and wastage'),
('production:wip:issue', 'Record corrugated WIP receipts and issues'),
('production:rework:record', 'Record traceable Production rework');
INSERT INTO role_permissions(role_code, permission_code)
SELECT 'ADMIN', code FROM permissions WHERE code LIKE 'production:%';
