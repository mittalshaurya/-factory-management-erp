CREATE TABLE sales_customers (
    id UUID PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(10) NOT NULL CHECK (category IN ('PARAS', 'OTHERS')),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);

CREATE INDEX ix_sales_customers_category_active_name
    ON sales_customers (category, active, lower(name));

INSERT INTO permissions (code, description) VALUES
    ('sales:read', 'View Sales customer records'),
    ('sales:write', 'Create and update Sales customer records');

-- The finer Sales role/department matrix remains open. Keep this increment Admin-only.
INSERT INTO role_permissions (role_code, permission_code) VALUES
    ('ADMIN', 'sales:read'),
    ('ADMIN', 'sales:write');
