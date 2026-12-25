-- V23: trace customer returns from Sales through Warehouse receipt and independent Quality disposition.
-- Original Dispatch ISSUE movements and original finished-box QR records remain immutable.
-- Quality-approved returns post a separate RETURN_IN movement; the original dispatched QR is never reactivated.
CREATE TABLE sales_customer_returns (
    id UUID PRIMARY KEY,
    return_reference VARCHAR(80) NOT NULL UNIQUE,
    sales_order_id UUID NOT NULL REFERENCES sales_orders(id) ON DELETE RESTRICT,
    sales_dispatch_request_id UUID NOT NULL REFERENCES sales_dispatch_requests(id) ON DELETE RESTRICT,
    delivery_confirmation_id UUID NOT NULL REFERENCES sales_dispatch_delivery_confirmations(id) ON DELETE RESTRICT,
    dispatch_shipment_id UUID NOT NULL,
    requested_quantity NUMERIC(14,3) NOT NULL
        CHECK (requested_quantity > 0 AND requested_quantity = trunc(requested_quantity)),
    customer_findings VARCHAR(1000) NOT NULL CHECK (length(btrim(customer_findings)) > 0),
    evidence_reference VARCHAR(240),
    reported_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    reported_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_sales_customer_returns_order ON sales_customer_returns(sales_order_id, reported_at DESC);
CREATE INDEX ix_sales_customer_returns_shipment ON sales_customer_returns(dispatch_shipment_id, reported_at DESC);
CREATE INDEX ix_sales_customer_returns_request ON sales_customer_returns(sales_dispatch_request_id, reported_at DESC);

CREATE TABLE warehouse_customer_return_receipts (
    id UUID PRIMARY KEY,
    sales_customer_return_id UUID NOT NULL,
    dispatch_shipment_id UUID NOT NULL,
    original_finished_box_id UUID NOT NULL,
    original_box_code VARCHAR(80) NOT NULL,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    location_id UUID NOT NULL REFERENCES storage_locations(id) ON DELETE RESTRICT,
    receipt_status VARCHAR(24) NOT NULL DEFAULT 'PENDING_QUALITY'
        CHECK (receipt_status IN ('PENDING_QUALITY','HELD','QUALITY_APPROVED','REJECTED')),
    received_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    received_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    quality_decision_reference UUID,
    quality_decided_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    quality_decided_at TIMESTAMPTZ,
    stock_movement_id UUID UNIQUE REFERENCES warehouse_stock_movements(id) ON DELETE RESTRICT,
    CONSTRAINT uq_customer_return_original_box UNIQUE (original_finished_box_id),
    CONSTRAINT ck_customer_return_quality_state CHECK (
        (receipt_status = 'PENDING_QUALITY' AND quality_decision_reference IS NULL
            AND quality_decided_by IS NULL AND quality_decided_at IS NULL AND stock_movement_id IS NULL)
        OR (receipt_status = 'HELD' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by IS NOT NULL AND quality_decided_at IS NOT NULL AND stock_movement_id IS NULL)
        OR (receipt_status = 'QUALITY_APPROVED' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by IS NOT NULL AND quality_decided_at IS NOT NULL AND stock_movement_id IS NOT NULL)
        OR (receipt_status = 'REJECTED' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by IS NOT NULL AND quality_decided_at IS NOT NULL AND stock_movement_id IS NULL)
    )
);
CREATE INDEX ix_warehouse_customer_return_receipts_status
    ON warehouse_customer_return_receipts(receipt_status, received_at);
CREATE INDEX ix_warehouse_customer_return_receipts_return
    ON warehouse_customer_return_receipts(sales_customer_return_id, received_at);
ALTER TABLE warehouse_customer_return_receipts
    ADD COLUMN returned_finished_box_id UUID UNIQUE
        REFERENCES warehouse_finished_boxes(id) ON DELETE RESTRICT;
ALTER TABLE warehouse_finished_boxes
    ADD COLUMN customer_return_receipt_id UUID UNIQUE
        REFERENCES warehouse_customer_return_receipts(id) ON DELETE RESTRICT;
CREATE INDEX ix_finished_boxes_customer_return
    ON warehouse_finished_boxes(customer_return_receipt_id)
    WHERE customer_return_receipt_id IS NOT NULL;
ALTER TABLE warehouse_customer_return_receipts
    ADD CONSTRAINT ck_customer_return_replacement_box CHECK (
        (receipt_status = 'QUALITY_APPROVED' AND returned_finished_box_id IS NOT NULL)
        OR (receipt_status <> 'QUALITY_APPROVED' AND returned_finished_box_id IS NULL)
    );
ALTER TABLE warehouse_finished_boxes
    ADD CONSTRAINT ck_returned_finished_box_quality_state CHECK (
        customer_return_receipt_id IS NULL
        OR (status = 'AVAILABLE' AND quality_decision_reference IS NOT NULL
            AND quality_decided_by_account_id IS NOT NULL AND quality_decided_at IS NOT NULL
            AND stock_movement_id IS NOT NULL)
    );

-- Every Quality-approved return receives a fresh QR identity. The original dispatched
-- box row and its ISSUE movement are never reactivated or overwritten.


CREATE TABLE quality_customer_return_inspections (
    id UUID PRIMARY KEY,
    idempotency_key VARCHAR(120) NOT NULL UNIQUE,
    warehouse_customer_return_receipt_id UUID NOT NULL,
    sales_customer_return_id UUID NOT NULL,
    original_finished_box_id UUID NOT NULL,
    original_box_code VARCHAR(80) NOT NULL,
    item_id UUID NOT NULL,
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    inspected_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    disposition VARCHAR(16) NOT NULL CHECK (disposition IN ('APPROVED','HELD','REJECTED')),
    inspection_notes VARCHAR(2000) NOT NULL CHECK (length(btrim(inspection_notes)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_quality_customer_return_inspections_receipt
    ON quality_customer_return_inspections(warehouse_customer_return_receipt_id, inspected_at DESC);

CREATE TABLE sales_customer_return_resolutions (
    id UUID PRIMARY KEY,
    sales_customer_return_id UUID NOT NULL REFERENCES sales_customer_returns(id) ON DELETE RESTRICT,
    revision_number INTEGER NOT NULL CHECK (revision_number > 0),
    disposition VARCHAR(24) NOT NULL CHECK (disposition IN ('REDELIVER','CREDIT')),
    accounted_quantity NUMERIC(14,3) NOT NULL CHECK (accounted_quantity >= 0),
    reason VARCHAR(1000) NOT NULL CHECK (length(btrim(reason)) > 0),
    reviewed_evidence_reference VARCHAR(240),
    follow_up_dispatch_request_id UUID REFERENCES sales_dispatch_requests(id) ON DELETE RESTRICT,
    resolved_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    resolved_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_customer_return_resolution_revision
        UNIQUE (sales_customer_return_id, revision_number)
);
CREATE INDEX ix_sales_customer_return_resolutions_latest
    ON sales_customer_return_resolutions(sales_customer_return_id, revision_number DESC);

-- Extend the immutable Warehouse ledger with an explicit customer-return inbound movement.
ALTER TABLE warehouse_stock_movements
    DROP CONSTRAINT warehouse_stock_movements_movement_type_check;
ALTER TABLE warehouse_stock_movements
    ADD CONSTRAINT warehouse_stock_movements_movement_type_check
    CHECK (movement_type IN (
        'INWARD','RETURN_IN','ISSUE','TRANSFER_OUT','TRANSFER_IN','ADJUSTMENT','REVERSAL'
    ));
ALTER TABLE warehouse_stock_movements
    DROP CONSTRAINT ck_warehouse_movement_location;
ALTER TABLE warehouse_stock_movements
    ADD CONSTRAINT ck_warehouse_movement_location CHECK (
        (movement_type IN ('INWARD','RETURN_IN') AND source_location_id IS NULL
            AND destination_location_id IS NOT NULL)
        OR (movement_type = 'ISSUE' AND source_location_id IS NOT NULL AND destination_location_id IS NULL)
        OR (movement_type = 'TRANSFER_OUT' AND source_location_id IS NOT NULL
            AND destination_location_id IS NULL AND transfer_group_id IS NOT NULL)
        OR (movement_type = 'TRANSFER_IN' AND source_location_id IS NULL
            AND destination_location_id IS NOT NULL AND transfer_group_id IS NOT NULL)
        OR movement_type IN ('ADJUSTMENT','REVERSAL')
    );

-- All Quality decisions and Sales return resolutions are append-only.
CREATE FUNCTION prevent_customer_return_mutation() RETURNS trigger
LANGUAGE plpgsql AS $fn$
BEGIN
    RAISE EXCEPTION '% rows are immutable; append a new decision instead', TG_TABLE_NAME
        USING ERRCODE = '55000';
END;
$fn$;
CREATE TRIGGER trg_sales_customer_returns_immutable
    BEFORE UPDATE OR DELETE ON sales_customer_returns
    FOR EACH ROW EXECUTE FUNCTION prevent_customer_return_mutation();
CREATE TRIGGER trg_quality_customer_return_inspections_immutable
    BEFORE UPDATE OR DELETE ON quality_customer_return_inspections
    FOR EACH ROW EXECUTE FUNCTION prevent_customer_return_mutation();
CREATE TRIGGER trg_sales_customer_return_resolutions_immutable
    BEFORE UPDATE OR DELETE ON sales_customer_return_resolutions
    FOR EACH ROW EXECUTE FUNCTION prevent_customer_return_mutation();

-- Reuse the existing independent finished-box inspection authority for returned-box inspection.
-- No new permission or role grant is introduced.
