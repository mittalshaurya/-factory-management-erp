-- Warehouse owns the authoritative raw-material stock ledger.
-- Purchase and Quality references remain opaque until their feature branches are integrated.
CREATE TABLE warehouse_inwards (
    id UUID PRIMARY KEY,
    purchase_goods_receipt_id UUID NOT NULL,
    purchase_goods_receipt_line_id UUID NOT NULL,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    source_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    destination_location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    source_received_quantity NUMERIC(20,6) NOT NULL CHECK (source_received_quantity > 0),
    physically_checked_quantity NUMERIC(20,6) NOT NULL CHECK (physically_checked_quantity > 0),
    checked_base_quantity NUMERIC(20,6) NOT NULL CHECK (checked_base_quantity > 0),
    discrepancy_note VARCHAR(1000),
    disposition_status VARCHAR(24) NOT NULL DEFAULT 'PENDING'
        CHECK (disposition_status IN ('PENDING', 'ACCEPTED', 'HELD', 'REJECTED')),
    released_base_quantity NUMERIC(20,6),
    disposition_reference_type VARCHAR(40),
    disposition_reference_id UUID,
    recorded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_warehouse_inward_gr_line UNIQUE (purchase_goods_receipt_line_id),
    CONSTRAINT ck_warehouse_inward_release CHECK (
        (disposition_status = 'ACCEPTED'
            AND released_base_quantity > 0
            AND released_base_quantity <= checked_base_quantity
            AND disposition_reference_type IS NOT NULL
            AND disposition_reference_id IS NOT NULL)
        OR
        (disposition_status <> 'ACCEPTED' AND released_base_quantity IS NULL)
    ),
    CONSTRAINT ck_warehouse_inward_disposition_ref CHECK (
        (disposition_reference_type IS NULL AND disposition_reference_id IS NULL)
        OR (disposition_reference_type IS NOT NULL AND disposition_reference_id IS NOT NULL)
    )
);
CREATE INDEX ix_warehouse_inwards_item_time ON warehouse_inwards (item_id, recorded_at DESC);
CREATE INDEX ix_warehouse_inwards_status_time ON warehouse_inwards (disposition_status, recorded_at DESC);

CREATE TABLE stock_reels (
    id UUID PRIMARY KEY,
    inward_id UUID NOT NULL REFERENCES warehouse_inwards(id) ON DELETE RESTRICT,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    reel_number VARCHAR(100),
    original_base_quantity NUMERIC(20,6) NOT NULL CHECK (original_base_quantity > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_stock_reels_item ON stock_reels (item_id, created_at);
CREATE INDEX ix_stock_reels_inward ON stock_reels (inward_id);

CREATE TABLE stock_movements (
    id UUID PRIMARY KEY,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES stock_reels(id) ON DELETE RESTRICT,
    movement_type VARCHAR(20) NOT NULL
        CHECK (movement_type IN ('INWARD', 'ISSUE', 'TRANSFER', 'ADJUSTMENT', 'REVERSAL')),
    quantity_base NUMERIC(20,6) NOT NULL CHECK (quantity_base > 0),
    source_location_id UUID REFERENCES storage_locations(id) ON DELETE RESTRICT,
    destination_location_id UUID REFERENCES storage_locations(id) ON DELETE RESTRICT,
    source_system VARCHAR(40),
    source_reference_id UUID,
    idempotency_key VARCHAR(160) NOT NULL,
    reversal_of_id UUID UNIQUE REFERENCES stock_movements(id) ON DELETE RESTRICT,
    reason VARCHAR(500),
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_stock_movement_idempotency UNIQUE (idempotency_key),
    CONSTRAINT ck_stock_movement_locations CHECK (
        (movement_type = 'INWARD' AND source_location_id IS NULL AND destination_location_id IS NOT NULL)
        OR (movement_type = 'ISSUE' AND source_location_id IS NOT NULL AND destination_location_id IS NULL)
        OR (movement_type = 'TRANSFER' AND source_location_id IS NOT NULL
            AND destination_location_id IS NOT NULL AND source_location_id <> destination_location_id)
        OR (movement_type IN ('ADJUSTMENT', 'REVERSAL')
            AND (source_location_id IS NOT NULL OR destination_location_id IS NOT NULL))
    ),
    CONSTRAINT ck_stock_movement_source CHECK (
        (source_system IS NULL AND source_reference_id IS NULL)
        OR (source_system IS NOT NULL AND source_reference_id IS NOT NULL)
    ),
    CONSTRAINT ck_stock_movement_reversal CHECK (
        (movement_type = 'REVERSAL' AND reversal_of_id IS NOT NULL)
        OR (movement_type <> 'REVERSAL' AND reversal_of_id IS NULL)
    )
);
CREATE INDEX ix_stock_movements_item_time ON stock_movements (item_id, occurred_at DESC);
CREATE INDEX ix_stock_movements_reel_time ON stock_movements (reel_id, occurred_at DESC);
CREATE INDEX ix_stock_movements_source ON stock_movements (source_system, source_reference_id)
    WHERE source_reference_id IS NOT NULL;

CREATE TABLE stock_reservations (
    id UUID PRIMARY KEY,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES stock_reels(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    source_type VARCHAR(40) NOT NULL,
    source_id UUID NOT NULL,
    quantity_base NUMERIC(20,6) NOT NULL CHECK (quantity_base > 0),
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE'
        CHECK (status IN ('ACTIVE', 'RELEASED', 'CONSUMED')),
    idempotency_key VARCHAR(160) NOT NULL,
    reason VARCHAR(500),
    created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closed_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    closed_at TIMESTAMPTZ,
    CONSTRAINT uq_stock_reservation_idempotency UNIQUE (idempotency_key),
    CONSTRAINT ck_stock_reservation_close CHECK (
        (status = 'ACTIVE' AND closed_by IS NULL AND closed_at IS NULL)
        OR (status <> 'ACTIVE' AND closed_by IS NOT NULL AND closed_at IS NOT NULL)
    )
);
CREATE INDEX ix_stock_reservations_active ON stock_reservations (item_id, location_id)
    WHERE status = 'ACTIVE';
CREATE INDEX ix_stock_reservations_source ON stock_reservations (source_type, source_id);

CREATE TABLE stocktakes (
    id UUID PRIMARY KEY,
    stocktake_date DATE NOT NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'SUBMITTED', 'APPROVED', 'REJECTED')),
    counted_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    submitted_at TIMESTAMPTZ,
    approved_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    approved_at TIMESTAMPTZ,
    review_note VARCHAR(1000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_stocktake_review CHECK (
        (status IN ('DRAFT', 'SUBMITTED') AND approved_by IS NULL AND approved_at IS NULL)
        OR (status IN ('APPROVED', 'REJECTED') AND approved_by IS NOT NULL AND approved_at IS NOT NULL)
    )
);
CREATE TABLE stocktake_lines (
    id UUID PRIMARY KEY,
    stocktake_id UUID NOT NULL REFERENCES stocktakes(id) ON DELETE RESTRICT,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES stock_reels(id) ON DELETE RESTRICT,
    book_quantity_base NUMERIC(20,6) NOT NULL CHECK (book_quantity_base >= 0),
    physical_quantity_base NUMERIC(20,6) CHECK (physical_quantity_base >= 0),
    variance_base NUMERIC(20,6),
    counted_at TIMESTAMPTZ,
    CONSTRAINT uq_stocktake_scope UNIQUE NULLS NOT DISTINCT (stocktake_id, item_id, location_id, reel_id),
    CONSTRAINT ck_stocktake_line_count CHECK (
        (physical_quantity_base IS NULL AND variance_base IS NULL AND counted_at IS NULL)
        OR (physical_quantity_base IS NOT NULL AND variance_base IS NOT NULL AND counted_at IS NOT NULL)
    )
);
CREATE INDEX ix_stocktake_lines_header ON stocktake_lines (stocktake_id);

-- Warehouse access remains Admin-only until the individual-account role matrix is approved.
INSERT INTO permissions (code, description) VALUES
    ('warehouse:read', 'View Warehouse stock, inward, movement and stocktake records'),
    ('warehouse:write', 'Record Warehouse inward, movements, reservations and stocktakes');
INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'warehouse:read'), ('ADMIN', 'warehouse:write');

-- Posted movements are append-only. Corrections must be new linked reversal rows.
CREATE OR REPLACE FUNCTION reject_stock_movement_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Stock movements are immutable; create a linked reversal instead.';
END;
$$;

CREATE TRIGGER trg_stock_movements_immutable
BEFORE UPDATE OR DELETE ON stock_movements
FOR EACH ROW EXECUTE FUNCTION reject_stock_movement_mutation();
