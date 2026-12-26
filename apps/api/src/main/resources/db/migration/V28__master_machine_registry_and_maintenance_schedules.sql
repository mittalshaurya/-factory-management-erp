-- Master Data owns canonical machine identity and permanent QR payloads.
CREATE TABLE master_machines (
    id UUID PRIMARY KEY,
    machine_code VARCHAR(64) NOT NULL,
    name VARCHAR(180) NOT NULL,
    machine_type VARCHAR(60) NOT NULL,
    manufacturer VARCHAR(120),
    model_number VARCHAR(120),
    serial_number VARCHAR(120),
    specification_notes TEXT,
    installation_date DATE,
    location_description VARCHAR(200),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    qr_payload VARCHAR(36) NOT NULL,
    created_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    updated_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_master_machine_qr_uuid CHECK (qr_payload ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
);
CREATE UNIQUE INDEX uq_master_machines_code_ci ON master_machines (lower(machine_code));
CREATE UNIQUE INDEX uq_master_machines_qr_payload ON master_machines (qr_payload);
CREATE INDEX ix_master_machines_active_name ON master_machines (active, lower(name));

-- Existing text references remain intact. Legacy rows are deliberately not backfilled.
ALTER TABLE maintenance_breakdowns
    ADD COLUMN machine_id UUID CONSTRAINT fk_maintenance_breakdowns_machine REFERENCES master_machines(id) ON DELETE RESTRICT;
CREATE INDEX ix_maintenance_breakdowns_machine_time
    ON maintenance_breakdowns (machine_id, reported_at DESC);

-- Maintenance owns recurring preventive schedules and their immutable inspection history.
CREATE TABLE maintenance_preventive_schedules (
    id UUID PRIMARY KEY,
    machine_id UUID NOT NULL REFERENCES master_machines(id) ON DELETE RESTRICT,
    title VARCHAR(180) NOT NULL,
    instructions TEXT,
    interval_days INTEGER NOT NULL,
    next_due_date DATE NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    updated_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_machine_schedule_interval CHECK (interval_days BETWEEN 1 AND 3650),
    CONSTRAINT uq_maintenance_schedule_machine_pair UNIQUE (id, machine_id)
);
CREATE INDEX ix_maintenance_schedules_machine_due
    ON maintenance_preventive_schedules (machine_id, next_due_date, active);

CREATE TABLE maintenance_preventive_inspections (
    id UUID PRIMARY KEY,
    schedule_id UUID NOT NULL,
    machine_id UUID NOT NULL,
    due_date_snapshot DATE NOT NULL,
    performed_by_account_id UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    performed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    result VARCHAR(8) NOT NULL,
    notes TEXT,
    CONSTRAINT fk_maintenance_inspection_schedule_machine
        FOREIGN KEY (schedule_id, machine_id)
        REFERENCES maintenance_preventive_schedules(id, machine_id) ON DELETE RESTRICT,
    CONSTRAINT ck_machine_inspection_result CHECK (result IN ('PASS', 'FAIL'))
);
CREATE INDEX ix_maintenance_inspections_machine_time
    ON maintenance_preventive_inspections (machine_id, performed_at DESC, id DESC);
CREATE INDEX ix_maintenance_inspections_schedule_time
    ON maintenance_preventive_inspections (schedule_id, performed_at DESC, id DESC);

INSERT INTO permissions (code, description)
VALUES ('maintenance:schedule:manage', 'Create and update preventive maintenance schedules');

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('ADMIN', 'maintenance:schedule:manage');
