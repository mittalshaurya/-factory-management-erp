-- Warehouse-owned finished-box storage foundation.
-- V15 is reserved for the parallel Quality -> Warehouse inward-disposition feature.
-- Quality and Production references remain scalar integration references; their tables are not duplicated.

CREATE TABLE warehouse_finished_box_batches (
    id UUID PRIMARY KEY,
    batch_reference VARCHAR(80) NOT NULL UNIQUE,
    production_job_card_reference VARCHAR(120) NOT NULL,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    box_count INTEGER NOT NULL CHECK (box_count > 0 AND box_count <= 5000),
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING_QUALITY'
        CHECK (status IN ('PENDING_QUALITY', 'PARTIALLY_CLEARED', 'CLEARED', 'REJECTED')),
    created_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_finished_box_batches_job ON warehouse_finished_box_batches
    (production_job_card_reference, created_at DESC);
CREATE INDEX ix_finished_box_batches_status ON warehouse_finished_box_batches
    (status, created_at DESC);
CREATE INDEX ix_finished_box_batches_location ON warehouse_finished_box_batches
    (location_id, status);

CREATE TABLE warehouse_finished_boxes (
    id UUID PRIMARY KEY,
    batch_id UUID NOT NULL REFERENCES warehouse_finished_box_batches(id) ON DELETE RESTRICT,
    box_code VARCHAR(80) NOT NULL UNIQUE,
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING_QUALITY'
        CHECK (status IN ('PENDING_QUALITY', 'HELD', 'AVAILABLE', 'REJECTED')),
    quality_decision_reference UUID,
    quality_decided_by_account_id UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    quality_decided_at TIMESTAMPTZ,
    stock_movement_id UUID UNIQUE REFERENCES warehouse_stock_movements(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_finished_box_quality_decision CHECK (
        (status = 'PENDING_QUALITY' AND quality_decision_reference IS NULL
            AND quality_decided_by_account_id IS NULL AND quality_decided_at IS NULL
            AND stock_movement_id IS NULL)
        OR (status = 'HELD' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by_account_id IS NOT NULL AND quality_decided_at IS NOT NULL
            AND stock_movement_id IS NULL)
        OR (status = 'AVAILABLE' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by_account_id IS NOT NULL AND quality_decided_at IS NOT NULL
            AND stock_movement_id IS NOT NULL)
        OR (status = 'REJECTED' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by_account_id IS NOT NULL AND quality_decided_at IS NOT NULL
            AND stock_movement_id IS NULL)
    )
);
CREATE INDEX ix_finished_boxes_batch_status ON warehouse_finished_boxes(batch_id, status, box_code);
CREATE INDEX ix_finished_boxes_status ON warehouse_finished_boxes(status, created_at DESC);
