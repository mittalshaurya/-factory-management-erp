-- Sales-owned customer delivery evidence and Admin discrepancy disposition.
-- Dispatch shipment IDs are scalar references: Dispatch remains the source of truth.
ALTER TABLE sales_orders
    ADD COLUMN closed_at TIMESTAMPTZ,
    ADD COLUMN closed_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT;

CREATE TABLE sales_dispatch_delivery_confirmations (
    id UUID PRIMARY KEY,
    sales_order_id UUID NOT NULL REFERENCES sales_orders(id) ON DELETE RESTRICT,
    sales_dispatch_request_id UUID NOT NULL REFERENCES sales_dispatch_requests(id) ON DELETE RESTRICT,
    dispatch_shipment_id UUID NOT NULL,
    revision_number INTEGER NOT NULL CHECK (revision_number > 0),
    outcome VARCHAR(32) NOT NULL CHECK (outcome IN (
        'DELIVERED', 'PARTIAL_DELIVERY', 'DISCREPANCY_REPORTED',
        'FAILED', 'REFUSED', 'RETURN_REPORTED'
    )),
    delivered_quantity NUMERIC(14,3) NOT NULL CHECK (delivered_quantity >= 0),
    customer_confirmer VARCHAR(160) NOT NULL,
    evidence_reference VARCHAR(240),
    customer_findings VARCHAR(1000),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    confirmed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_delivery_confirmation_revision
        UNIQUE (sales_dispatch_request_id, revision_number)
);
CREATE INDEX ix_sales_delivery_confirmation_order
    ON sales_dispatch_delivery_confirmations(sales_order_id, confirmed_at DESC);
CREATE INDEX ix_sales_delivery_confirmation_shipment
    ON sales_dispatch_delivery_confirmations(dispatch_shipment_id, revision_number DESC);

CREATE TABLE sales_dispatch_delivery_resolutions (
    id UUID PRIMARY KEY,
    delivery_confirmation_id UUID NOT NULL
        REFERENCES sales_dispatch_delivery_confirmations(id) ON DELETE RESTRICT,
    revision_number INTEGER NOT NULL CHECK (revision_number > 0),
    disposition VARCHAR(120) NOT NULL,
    accounted_quantity NUMERIC(14,3) NOT NULL CHECK (accounted_quantity >= 0),
    reason VARCHAR(1000) NOT NULL,
    reviewed_evidence_reference VARCHAR(240),
    resolved_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    resolved_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_delivery_resolution_revision
        UNIQUE (delivery_confirmation_id, revision_number)
);
CREATE INDEX ix_sales_delivery_resolutions_latest
    ON sales_dispatch_delivery_resolutions(delivery_confirmation_id, revision_number DESC);

-- Corrections are appended as new revisions; prior customer evidence and Admin
-- dispositions remain immutable and auditable.
CREATE TRIGGER trg_sales_delivery_confirmations_immutable
    BEFORE UPDATE OR DELETE ON sales_dispatch_delivery_confirmations
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_version_mutation();

CREATE TRIGGER trg_sales_delivery_resolutions_immutable
    BEFORE UPDATE OR DELETE ON sales_dispatch_delivery_resolutions
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_version_mutation();
