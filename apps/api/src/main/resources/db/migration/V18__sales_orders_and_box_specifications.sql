-- Sales Order and reusable Box Specification foundation.
-- Additive only: existing customer and Production records remain intact.
-- Specification attributes are deliberately flexible JSONB because factory
-- dimensions, units, tolerances and source-form fields have not been supplied.

CREATE TABLE sales_box_specifications (
    id UUID PRIMARY KEY,
    specification_code VARCHAR(64) NOT NULL,
    name VARCHAR(180) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX uq_sales_box_specifications_code_ci
    ON sales_box_specifications (lower(specification_code));
CREATE INDEX ix_sales_box_specifications_active_name
    ON sales_box_specifications (active, lower(name));

CREATE TABLE sales_box_specification_versions (
    id UUID PRIMARY KEY,
    specification_id UUID NOT NULL
        REFERENCES sales_box_specifications(id) ON DELETE RESTRICT,
    version_number INTEGER NOT NULL CHECK (version_number > 0),
    attributes JSONB NOT NULL DEFAULT '{}'::jsonb
        CHECK (jsonb_typeof(attributes) = 'object'),
    change_reason VARCHAR(500) NOT NULL,
    created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_box_specification_version
        UNIQUE (specification_id, version_number)
);
CREATE INDEX ix_sales_box_specification_versions_latest
    ON sales_box_specification_versions (specification_id, version_number DESC);

CREATE TABLE sales_orders (
    id UUID PRIMARY KEY,
    sales_order_number VARCHAR(60) NOT NULL,
    customer_id UUID NOT NULL REFERENCES sales_customers(id) ON DELETE RESTRICT,
    sales_group VARCHAR(10) NOT NULL CHECK (sales_group IN ('PARAS', 'OTHERS')),
    box_specification_version_id UUID NOT NULL
        REFERENCES sales_box_specification_versions(id) ON DELETE RESTRICT,
    order_quantity NUMERIC(14,3) NOT NULL CHECK (order_quantity > 0),
    quantity_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    due_date DATE NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'DRAFT',
    notes TEXT,
    created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    revision_number INTEGER NOT NULL DEFAULT 1 CHECK (revision_number > 0),
    version BIGINT NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX uq_sales_orders_number_ci
    ON sales_orders (lower(sales_order_number));
CREATE INDEX ix_sales_orders_customer_date
    ON sales_orders (customer_id, due_date DESC);
CREATE INDEX ix_sales_orders_group_status_due
    ON sales_orders (sales_group, status, due_date);
CREATE INDEX ix_sales_orders_specification
    ON sales_orders (box_specification_version_id);

-- Every order amendment appends a complete snapshot. The current header is a
-- query-friendly projection; historical versions are immutable evidence.
CREATE TABLE sales_order_versions (
    id UUID PRIMARY KEY,
    sales_order_id UUID NOT NULL
        REFERENCES sales_orders(id) ON DELETE RESTRICT,
    version_number INTEGER NOT NULL CHECK (version_number > 0),
    box_specification_version_id UUID NOT NULL
        REFERENCES sales_box_specification_versions(id) ON DELETE RESTRICT,
    snapshot JSONB NOT NULL CHECK (jsonb_typeof(snapshot) = 'object'),
    change_reason VARCHAR(500) NOT NULL,
    changed_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_order_version UNIQUE (sales_order_id, version_number)
);
CREATE INDEX ix_sales_order_versions_history
    ON sales_order_versions (sales_order_id, version_number DESC);

-- Version rows are append-only. Corrections are new versions, never edits to
-- the historical specification or order snapshot.
CREATE FUNCTION prevent_sales_version_mutation() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% rows are immutable; append a new version instead', TG_TABLE_NAME
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER trg_sales_box_specification_versions_immutable
    BEFORE UPDATE OR DELETE ON sales_box_specification_versions
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_version_mutation();

CREATE TRIGGER trg_sales_order_versions_immutable
    BEFORE UPDATE OR DELETE ON sales_order_versions
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_version_mutation();

INSERT INTO permissions (code, description) VALUES
    ('sales:specifications:read', 'View reusable Box Specification masters and versions'),
    ('sales:specifications:write', 'Create and maintain reusable Box Specification masters and versions'),
    ('sales:orders:read', 'View Sales Orders and revision history'),
    ('sales:orders:write', 'Create and amend Sales Orders');

-- The Sales role/delegate matrix is not yet approved. Keep new order and
-- specification permissions Admin-only, consistent with the customer slice.
INSERT INTO role_permissions (role_code, permission_code)
SELECT 'ADMIN', code
FROM permissions
WHERE code IN (
    'sales:specifications:read',
    'sales:specifications:write',
    'sales:orders:read',
    'sales:orders:write'
);
