-- Controlled Sales Order cancellation after Production has begun.
-- Each owning module stores only a scalar reference to the Sales cancellation.
-- No stock movement is rewritten and no held quantity is returned to availability.

CREATE TABLE sales_order_cancellations (
    id UUID PRIMARY KEY,
    sales_order_id UUID NOT NULL UNIQUE REFERENCES sales_orders(id) ON DELETE RESTRICT,
    sales_order_number_snapshot VARCHAR(60) NOT NULL,
    reason VARCHAR(1000) NOT NULL,
    production_started BOOLEAN NOT NULL CHECK (production_started = TRUE),
    affected_job_card_count INTEGER NOT NULL CHECK (affected_job_card_count > 0),
    affected_wip_quantity NUMERIC(20,6) NOT NULL CHECK (affected_wip_quantity >= 0),
    affected_finished_box_count INTEGER NOT NULL CHECK (affected_finished_box_count >= 0),
    affected_reservation_count INTEGER NOT NULL CHECK (affected_reservation_count >= 0),
    affected_dispatch_count INTEGER NOT NULL CHECK (affected_dispatch_count >= 0),
    evidence_snapshot JSONB NOT NULL CHECK (jsonb_typeof(evidence_snapshot) = 'object'),
    cancelled_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    cancelled_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_sales_order_cancellations_time
    ON sales_order_cancellations(cancelled_at DESC);

-- Module-owned hold references. These are scalar references by design; Sales
-- does not own or directly mutate Production, Warehouse or Dispatch records.
ALTER TABLE production_job_cards
    ADD COLUMN cancellation_hold_id UUID;
CREATE INDEX ix_production_job_cancellation_hold
    ON production_job_cards(cancellation_hold_id)
    WHERE cancellation_hold_id IS NOT NULL;

ALTER TABLE production_corrugated_wip
    ADD COLUMN cancellation_hold_id UUID;
CREATE INDEX ix_production_wip_cancellation_hold
    ON production_corrugated_wip(cancellation_hold_id)
    WHERE cancellation_hold_id IS NOT NULL;

ALTER TABLE warehouse_finished_boxes
    ADD COLUMN cancellation_hold_id UUID;
CREATE INDEX ix_finished_boxes_cancellation_hold
    ON warehouse_finished_boxes(cancellation_hold_id)
    WHERE cancellation_hold_id IS NOT NULL;

ALTER TABLE warehouse_stock_reservations
    ADD COLUMN cancellation_hold_id UUID;
CREATE INDEX ix_stock_reservations_cancellation_hold
    ON warehouse_stock_reservations(cancellation_hold_id)
    WHERE cancellation_hold_id IS NOT NULL;

ALTER TABLE dispatch_shipments
    ADD COLUMN cancellation_hold_id UUID;
CREATE INDEX ix_dispatch_cancellation_hold
    ON dispatch_shipments(cancellation_hold_id)
    WHERE cancellation_hold_id IS NOT NULL;

-- The cancellation evidence is append-only. Later Admin disposition must be
-- recorded separately; this migration intentionally does not guess the
-- operational choices or automatically release/scrap/reassign held material.
CREATE TRIGGER trg_sales_order_cancellations_immutable
    BEFORE UPDATE OR DELETE ON sales_order_cancellations
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_version_mutation();
