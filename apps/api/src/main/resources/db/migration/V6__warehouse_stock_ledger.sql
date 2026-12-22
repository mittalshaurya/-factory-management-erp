-- Warehouse-owned stock ledger. Version 6 is provisional until module branches are integrated.
INSERT INTO permissions (code, description) VALUES
    ('warehouse:read', 'View Warehouse inward, stock and movement records'),
    ('warehouse:write', 'Record Warehouse inward, stock movements and stocktakes');

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'warehouse:read'), ('ADMIN', 'warehouse:write');

CREATE TABLE warehouse_inwards (
    id UUID PRIMARY KEY,
    goods_receipt_id UUID NOT NULL,
    goods_receipt_line_id UUID NOT NULL,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    source_quantity NUMERIC(20,6) NOT NULL CHECK (source_quantity > 0),
    source_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    checked_quantity NUMERIC(20,6) NOT NULL CHECK (checked_quantity > 0),
    checked_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    discrepancy_note TEXT,
    quality_decision_ref UUID,
    status VARCHAR(32) NOT NULL DEFAULT 'AWAITING_QUALITY'
        CHECK (status IN ('AWAITING_QUALITY', 'ACCEPTED', 'HELD', 'REJECTED')),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_warehouse_inward_receipt_line UNIQUE (goods_receipt_line_id)
);
CREATE INDEX ix_warehouse_inward_item_date ON warehouse_inwards (item_id, recorded_at DESC);
CREATE INDEX ix_warehouse_inward_location_status ON warehouse_inwards (location_id, status);

CREATE TABLE warehouse_stock_reels (
    id UUID PRIMARY KEY,
    inward_id UUID NOT NULL REFERENCES warehouse_inwards(id) ON DELETE RESTRICT,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    reel_label VARCHAR(120),
    initial_quantity NUMERIC(20,6) NOT NULL CHECK (initial_quantity > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_warehouse_reel_item ON warehouse_stock_reels (item_id, created_at);

CREATE TABLE warehouse_stock_movements (
    id UUID PRIMARY KEY,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES warehouse_stock_reels(id) ON DELETE RESTRICT,
    movement_type VARCHAR(32) NOT NULL
        CHECK (movement_type IN ('INWARD', 'ISSUE', 'TRANSFER_OUT', 'TRANSFER_IN', 'ADJUSTMENT', 'REVERSAL')),
    quantity NUMERIC(20,6) NOT NULL CHECK (quantity > 0),
    source_location_id UUID REFERENCES storage_locations(id) ON DELETE RESTRICT,
    destination_location_id UUID REFERENCES storage_locations(id) ON DELETE RESTRICT,
    source_system VARCHAR(40),
    source_record_id UUID,
    idempotency_key VARCHAR(160) NOT NULL UNIQUE,
    transfer_group_id UUID,
    reversal_of_id UUID REFERENCES warehouse_stock_movements(id) ON DELETE RESTRICT,
    reason VARCHAR(500),
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_warehouse_movement_location CHECK (
        (movement_type = 'INWARD' AND source_location_id IS NULL AND destination_location_id IS NOT NULL)
        OR (movement_type = 'ISSUE' AND source_location_id IS NOT NULL AND destination_location_id IS NULL)
        OR (movement_type = 'TRANSFER_OUT' AND source_location_id IS NOT NULL AND destination_location_id IS NULL AND transfer_group_id IS NOT NULL)
        OR (movement_type = 'TRANSFER_IN' AND source_location_id IS NULL AND destination_location_id IS NOT NULL AND transfer_group_id IS NOT NULL)
        OR movement_type IN ('ADJUSTMENT', 'REVERSAL')
    )
);
CREATE INDEX ix_warehouse_movement_item_time ON warehouse_stock_movements (item_id, occurred_at DESC);
CREATE INDEX ix_warehouse_movement_reel ON warehouse_stock_movements (reel_id, occurred_at);
CREATE INDEX ix_warehouse_movement_source ON warehouse_stock_movements (source_system, source_record_id);

CREATE TABLE warehouse_stock_reservations (
    id UUID PRIMARY KEY,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES warehouse_stock_reels(id) ON DELETE RESTRICT,
    quantity NUMERIC(20,6) NOT NULL CHECK (quantity > 0),
    source_system VARCHAR(40) NOT NULL,
    source_record_id UUID NOT NULL,
    idempotency_key VARCHAR(160) NOT NULL UNIQUE,
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'RELEASED', 'CONSUMED')),
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMPTZ
);
CREATE INDEX ix_warehouse_reservation_availability ON warehouse_stock_reservations (item_id, location_id, status);

CREATE TABLE warehouse_stocktakes (
    id UUID PRIMARY KEY,
    reference VARCHAR(80) NOT NULL UNIQUE,
    status VARCHAR(20) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'SUBMITTED', 'APPROVED', 'REJECTED')),
    counted_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    counted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    submitted_at TIMESTAMPTZ,
    reviewed_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    reviewed_at TIMESTAMPTZ,
    review_note VARCHAR(500)
);

CREATE TABLE warehouse_stocktake_lines (
    id UUID PRIMARY KEY,
    stocktake_id UUID NOT NULL REFERENCES warehouse_stocktakes(id) ON DELETE RESTRICT,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    reel_id UUID REFERENCES warehouse_stock_reels(id) ON DELETE RESTRICT,
    book_quantity NUMERIC(20,6) NOT NULL CHECK (book_quantity >= 0),
    physical_quantity NUMERIC(20,6) NOT NULL CHECK (physical_quantity >= 0),
    variance NUMERIC(20,6) GENERATED ALWAYS AS (physical_quantity - book_quantity) STORED,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_warehouse_stocktake_line UNIQUE (stocktake_id, item_id, location_id, reel_id)
);
CREATE INDEX ix_warehouse_stocktake_line_item ON warehouse_stocktake_lines (item_id, location_id);
CREATE UNIQUE INDEX uq_warehouse_stocktake_line_without_reel
    ON warehouse_stocktake_lines (stocktake_id, item_id, location_id) WHERE reel_id IS NULL;

CREATE FUNCTION prevent_warehouse_movement_mutation() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'Warehouse stock movements are immutable; post a linked reversal instead.';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_warehouse_movement_immutable
    BEFORE UPDATE OR DELETE ON warehouse_stock_movements
    FOR EACH ROW EXECUTE FUNCTION prevent_warehouse_movement_mutation();
