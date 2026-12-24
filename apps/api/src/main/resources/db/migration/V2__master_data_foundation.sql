CREATE TABLE units_of_measure (
    id UUID PRIMARY KEY,
    code VARCHAR(32) NOT NULL,
    name VARCHAR(100) NOT NULL,
    decimal_places SMALLINT NOT NULL DEFAULT 2
        CHECK (decimal_places BETWEEN 0 AND 6),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX uq_units_of_measure_code_ci ON units_of_measure (lower(code));

CREATE TABLE items (
    id UUID PRIMARY KEY,
    item_code VARCHAR(64) NOT NULL,
    name VARCHAR(180) NOT NULL,
    category VARCHAR(100),
    base_unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    specification_notes TEXT,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX uq_items_code_ci ON items (lower(item_code));
CREATE INDEX ix_items_active_name ON items (active, lower(name));
CREATE INDEX ix_items_base_unit ON items (base_unit_id);

CREATE TABLE item_unit_conversions (
    id UUID PRIMARY KEY,
    item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
    unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    factor_to_base NUMERIC(20,6) NOT NULL CHECK (factor_to_base > 0),
    is_base_unit BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_item_unit_conversion UNIQUE (item_id, unit_id),
    CONSTRAINT ck_base_unit_factor CHECK (NOT is_base_unit OR factor_to_base = 1.000000)
);
CREATE UNIQUE INDEX uq_item_single_base_conversion
    ON item_unit_conversions (item_id) WHERE is_base_unit;
CREATE INDEX ix_item_conversion_unit ON item_unit_conversions (unit_id, item_id);

CREATE TABLE storage_locations (
    id UUID PRIMARY KEY,
    code VARCHAR(40) NOT NULL,
    name VARCHAR(120) NOT NULL,
    location_type VARCHAR(60) NOT NULL,
    parent_id UUID REFERENCES storage_locations(id) ON DELETE RESTRICT,
    description TEXT,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_location_not_own_parent CHECK (parent_id IS NULL OR parent_id <> id)
);
CREATE UNIQUE INDEX uq_storage_location_code_ci ON storage_locations (lower(code));
CREATE INDEX ix_storage_location_parent_active ON storage_locations (parent_id, active);

INSERT INTO permissions (code, description) VALUES
    ('master:read', 'View units, item masters and storage locations'),
    ('master:write', 'Create, update and deactivate master data');

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'master:read'), ('ADMIN', 'master:write');
