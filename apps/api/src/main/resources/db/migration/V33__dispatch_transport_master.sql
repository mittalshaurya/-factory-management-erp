INSERT INTO permissions(code,description) VALUES ('dispatch:transport:manage','Create and deactivate Dispatch transporter, vehicle and driver master records') ON CONFLICT (code) DO NOTHING;
INSERT INTO role_permissions(role_code,permission_code) VALUES ('ADMIN','dispatch:transport:manage') ON CONFLICT DO NOTHING;

CREATE TABLE dispatch_transporters (
 id UUID PRIMARY KEY, transporter_code VARCHAR(20) NOT NULL UNIQUE,
 legal_name VARCHAR(160) NOT NULL, contact_name VARCHAR(120), phone VARCHAR(40), email VARCHAR(160),
 active BOOLEAN NOT NULL DEFAULT TRUE,
 created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE dispatch_vehicles (
 id UUID PRIMARY KEY, registration_number VARCHAR(40) NOT NULL UNIQUE,
 vehicle_type VARCHAR(80) NOT NULL, capacity_boxes INTEGER CHECK(capacity_boxes IS NULL OR capacity_boxes>0),
 transporter_id UUID REFERENCES dispatch_transporters(id) ON DELETE RESTRICT,
 active BOOLEAN NOT NULL DEFAULT TRUE,
 created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE dispatch_drivers (
 id UUID PRIMARY KEY, full_name VARCHAR(160) NOT NULL, phone VARCHAR(40),
 transporter_id UUID REFERENCES dispatch_transporters(id) ON DELETE RESTRICT,
 active BOOLEAN NOT NULL DEFAULT TRUE,
 created_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 updated_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_dispatch_vehicle_transporter ON dispatch_vehicles(transporter_id,active,registration_number);
CREATE INDEX ix_dispatch_driver_transporter ON dispatch_drivers(transporter_id,active,full_name);
SELECT erp_sync_register_table('public.dispatch_transporters'::regclass);
SELECT erp_sync_register_table('public.dispatch_vehicles'::regclass);
SELECT erp_sync_register_table('public.dispatch_drivers'::regclass);
