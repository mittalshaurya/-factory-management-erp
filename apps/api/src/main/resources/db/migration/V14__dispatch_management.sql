-- Branch-local migration number is intentionally high to avoid colliding with
-- independently developed module branches. Renumber during integration.
-- Flyway remains opt-in (ERP_FLYWAY_ENABLED=false by default).
INSERT INTO permissions(code, description) VALUES
 ('dispatch:read', 'View Dispatch shipment records and transporter updates'),
 ('dispatch:write', 'Create and update Dispatch shipment execution records'),
 ('dispatch:approve', 'Record Admin-authorised Dispatch exception approvals'),
 ('dispatch:complete', 'Complete loading and record factory exit')
 ON CONFLICT (code) DO NOTHING;

-- Do not grant these permissions to a department role by assumption.
INSERT INTO role_permissions(role_code, permission_code)
 SELECT 'ADMIN', code FROM permissions WHERE code LIKE 'dispatch:%'
 ON CONFLICT DO NOTHING;

CREATE TABLE dispatch_shipments (
    id UUID PRIMARY KEY,
    dispatch_reference VARCHAR(40) NOT NULL UNIQUE,
    sales_dispatch_request_reference VARCHAR(120) NOT NULL,
    sales_order_reference VARCHAR(120) NOT NULL,
    customer_reference VARCHAR(120),
    product_reference VARCHAR(120),
    order_quantity NUMERIC(14,3) NOT NULL CHECK (order_quantity > 0),
    warehouse_allocation_reference VARCHAR(120),
    warehouse_allocated_quantity NUMERIC(14,3) CHECK (warehouse_allocated_quantity IS NULL OR warehouse_allocated_quantity > 0),
    planned_shipment_quantity NUMERIC(14,3) NOT NULL CHECK (planned_shipment_quantity > 0),
    quantity_approval JSONB,
    status VARCHAR(24) NOT NULL CHECK (status IN ('ASSIGNED','READY_TO_LOAD','LOADING','DISPATCH_COMPLETED','CANCELLED')),
    transporter_reference VARCHAR(120),
    transporter_snapshot JSONB,
    vehicle_reference VARCHAR(120),
    vehicle_snapshot JSONB,
    driver_reference VARCHAR(120),
    driver_snapshot JSONB,
    final_box_quality_reference VARCHAR(120),
    final_box_quality_result VARCHAR(20) NOT NULL DEFAULT 'NOT_RECORDED'
       CHECK (final_box_quality_result IN ('NOT_RECORDED','PASSED','FAILED')),
    final_box_quality_severity VARCHAR(20) NOT NULL DEFAULT 'NONE'
       CHECK (final_box_quality_severity IN ('NONE','MINOR','CRITICAL')),
    final_box_quality_override JSONB,
    vehicle_quality_reference VARCHAR(120),
    vehicle_quality_result VARCHAR(20) NOT NULL DEFAULT 'NOT_RECORDED'
       CHECK (vehicle_quality_result IN ('NOT_RECORDED','PASSED','FAILED')),
    vehicle_quality_severity VARCHAR(20) NOT NULL DEFAULT 'NONE'
       CHECK (vehicle_quality_severity IN ('NONE','MINOR','CRITICAL')),
    vehicle_quality_override JSONB,
    delivery_challan_reference VARCHAR(120),
    actual_loaded_quantity NUMERIC(14,3) CHECK (actual_loaded_quantity IS NULL OR actual_loaded_quantity > 0),
    loading_started_at TIMESTAMPTZ,
    factory_exit_at TIMESTAMPTZ,
    sales_cancellation_reference VARCHAR(120),
    warehouse_reservation_release_reference VARCHAR(120),
    cancellation_approval JSONB,
    transporter_delivery_status VARCHAR(32) NOT NULL DEFAULT 'NOT_REPORTED'
       CHECK (transporter_delivery_status IN ('NOT_REPORTED','UPDATE_RECORDED','DELIVERY_REPORTED','DISCREPANCY_REPORTED')),
    created_by UUID NOT NULL REFERENCES user_accounts(id),
    updated_by UUID NOT NULL REFERENCES user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_dispatch_allocation_pair CHECK (
      (warehouse_allocation_reference IS NULL AND warehouse_allocated_quantity IS NULL)
      OR (warehouse_allocation_reference IS NOT NULL AND warehouse_allocated_quantity IS NOT NULL)
    ),
    CONSTRAINT ck_dispatch_exit_status CHECK (
      (status = 'DISPATCH_COMPLETED' AND factory_exit_at IS NOT NULL)
      OR (status <> 'DISPATCH_COMPLETED' AND factory_exit_at IS NULL)
    )
);
CREATE INDEX ix_dispatch_status_created ON dispatch_shipments(status, created_at DESC);
CREATE INDEX ix_dispatch_sales_order ON dispatch_shipments(sales_order_reference);
CREATE INDEX ix_dispatch_vehicle ON dispatch_shipments(vehicle_reference);

CREATE TABLE dispatch_transporter_updates (
    id UUID PRIMARY KEY,
    dispatch_id UUID NOT NULL REFERENCES dispatch_shipments(id),
    update_type VARCHAR(32) NOT NULL CHECK (update_type IN ('STATUS_UPDATE','DELIVERY_REPORTED','DISCREPANCY_REPORTED','DELIVERY_FAILED','RETURN_REPORTED')),
    reported_status VARCHAR(80),
    reported_location VARCHAR(160),
    reported_at TIMESTAMPTZ,
    transporter_reference VARCHAR(120),
    discrepancy_quantity NUMERIC(14,3) CHECK (discrepancy_quantity IS NULL OR discrepancy_quantity >= 0),
    discrepancy_note VARCHAR(1000),
    evidence_reference VARCHAR(240),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_dispatch_updates_shipment_time ON dispatch_transporter_updates(dispatch_id, recorded_at DESC);

CREATE TABLE dispatch_loading_events (
    id UUID PRIMARY KEY,
    dispatch_id UUID NOT NULL REFERENCES dispatch_shipments(id),
    event_type VARCHAR(24) NOT NULL CHECK (event_type IN ('LOADING_STARTED','QUANTITY_RECORDED','FACTORY_EXIT')),
    quantity NUMERIC(14,3) CHECK (quantity IS NULL OR quantity > 0),
    event_at TIMESTAMPTZ NOT NULL,
    note VARCHAR(500),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id),
    CONSTRAINT ck_dispatch_loading_event_quantity CHECK (
      (event_type = 'QUANTITY_RECORDED' AND quantity IS NOT NULL)
      OR (event_type <> 'QUANTITY_RECORDED')
    )
);
CREATE INDEX ix_dispatch_loading_events_shipment_time ON dispatch_loading_events(dispatch_id, event_at);
