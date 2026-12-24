CREATE TABLE suppliers (
    id UUID PRIMARY KEY,
    supplier_code VARCHAR(40) NOT NULL,
    name VARCHAR(180) NOT NULL,
    contact_person VARCHAR(150),
    phone VARCHAR(30),
    email VARCHAR(254),
    address TEXT,
    notes TEXT,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX uq_suppliers_code_ci ON suppliers (lower(supplier_code));
CREATE INDEX ix_suppliers_active_name ON suppliers (active, lower(name));

INSERT INTO permissions (code, description) VALUES
    ('purchases:read', 'View supplier, purchase order and goods receipt records'),
    ('purchases:write', 'Create and update supplier, purchase order and goods receipt records');

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'purchases:read'), ('ADMIN', 'purchases:write');
