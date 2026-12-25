-- Sales-owned dispatch request: one record represents one planned physical shipment.
-- Dispatch shipment IDs/references are scalar integration references, not cross-module FKs.
CREATE TABLE sales_dispatch_requests (
    id UUID PRIMARY KEY,
    sales_order_id UUID NOT NULL REFERENCES sales_orders(id) ON DELETE RESTRICT,
    sales_customer_id UUID NOT NULL REFERENCES sales_customers(id) ON DELETE RESTRICT,
    box_specification_version_id UUID NOT NULL REFERENCES sales_box_specification_versions(id) ON DELETE RESTRICT,
    quantity_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    request_reference VARCHAR(120) NOT NULL UNIQUE,
    sales_order_number_snapshot VARCHAR(60) NOT NULL,
    customer_reference VARCHAR(120) NOT NULL,
    customer_name_snapshot VARCHAR(160) NOT NULL,
    product_reference VARCHAR(120) NOT NULL,
    quantity_unit_code VARCHAR(32) NOT NULL,
    order_quantity NUMERIC(14,3) NOT NULL CHECK (order_quantity > 0),
    planned_shipment_quantity NUMERIC(14,3) NOT NULL
        CHECK (planned_shipment_quantity > 0 AND planned_shipment_quantity <= order_quantity),
    status VARCHAR(24) NOT NULL DEFAULT 'ASSIGNED'
        CHECK (status IN ('ASSIGNED','DISPATCH_CREATED','CANCELLED')),
    dispatch_shipment_id UUID UNIQUE,
    dispatch_reference VARCHAR(40),
    cancellation_reference VARCHAR(120),
    cancellation_reason VARCHAR(500),
    cancelled_at TIMESTAMPTZ,
    cancelled_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_sales_dispatch_request_handoff CHECK (
        (status = 'ASSIGNED' AND dispatch_shipment_id IS NULL AND dispatch_reference IS NULL)
        OR (status = 'DISPATCH_CREATED' AND dispatch_shipment_id IS NOT NULL AND dispatch_reference IS NOT NULL)
        OR status = 'CANCELLED'
    )
);
CREATE INDEX ix_sales_dispatch_requests_order ON sales_dispatch_requests(sales_order_id, created_at, id);
CREATE INDEX ix_sales_dispatch_requests_status ON sales_dispatch_requests(status, created_at);
