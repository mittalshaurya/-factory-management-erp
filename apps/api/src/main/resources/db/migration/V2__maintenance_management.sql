-- Additive Maintenance module schema. V1 Employee/User tables remain unchanged.
CREATE TABLE maintenance_breakdowns (
    id UUID PRIMARY KEY,
    machine_reference VARCHAR(120) NOT NULL,
    problem_description VARCHAR(2000) NOT NULL,
    reported_by_account_id UUID NOT NULL REFERENCES user_accounts(id),
    assigned_technician_employee_id UUID REFERENCES employees(id),
    status VARCHAR(20) NOT NULL DEFAULT 'REPORTED'
        CHECK (status IN ('REPORTED', 'ASSIGNED', 'IN_PROGRESS', 'CLOSED')),
    reported_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    repair_started_at TIMESTAMPTZ,
    closed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_maintenance_repair_start
        CHECK (status NOT IN ('IN_PROGRESS', 'CLOSED') OR repair_started_at IS NOT NULL),
    CONSTRAINT ck_maintenance_closed_at
        CHECK ((status = 'CLOSED' AND closed_at IS NOT NULL)
            OR (status <> 'CLOSED' AND closed_at IS NULL)),
    CONSTRAINT ck_maintenance_repair_order
        CHECK (repair_started_at IS NULL OR repair_started_at >= reported_at),
    CONSTRAINT ck_maintenance_close_order
        CHECK (closed_at IS NULL OR (repair_started_at IS NOT NULL AND closed_at >= repair_started_at))
);
CREATE INDEX ix_maintenance_breakdowns_status_reported
    ON maintenance_breakdowns (status, reported_at DESC);
CREATE INDEX ix_maintenance_breakdowns_machine_reported
    ON maintenance_breakdowns (machine_reference, reported_at DESC);
CREATE INDEX ix_maintenance_breakdowns_technician_status
    ON maintenance_breakdowns (assigned_technician_employee_id, status);

CREATE TABLE maintenance_breakdown_events (
    id UUID PRIMARY KEY,
    breakdown_id UUID NOT NULL REFERENCES maintenance_breakdowns(id) ON DELETE RESTRICT,
    event_type VARCHAR(32) NOT NULL
        CHECK (event_type IN (
            'REPORTED', 'TECHNICIAN_ASSIGNED', 'REPAIR_STARTED',
            'MACHINE_TEST_FAILED', 'MACHINE_TEST_PASSED'
        )),
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id),
    note VARCHAR(2000),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_maintenance_events_breakdown_time
    ON maintenance_breakdown_events (breakdown_id, occurred_at, id);

INSERT INTO permissions (code, description) VALUES
('maintenance:read', 'View maintenance breakdowns and repair history'),
('maintenance:report', 'Report machine breakdowns'),
('maintenance:assign', 'Assign technicians to breakdowns'),
('maintenance:work', 'Start repairs and record machine tests');

-- Admin receives the new module permissions, consistent with the V1 Admin baseline.
-- No EMPLOYEE role grants are made; department-specific grants require an approved role mapping.
INSERT INTO role_permissions (role_code, permission_code)
SELECT 'ADMIN', code FROM permissions
WHERE code IN ('maintenance:read', 'maintenance:report', 'maintenance:assign', 'maintenance:work');
