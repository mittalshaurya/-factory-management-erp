-- Maintenance owns breakdown and repair history only.
-- Machine and employee identities remain owned by their respective ERP modules.
CREATE TABLE maintenance_breakdowns (
    id UUID PRIMARY KEY,
    machine_reference VARCHAR(100) NOT NULL,
    problem_description TEXT NOT NULL,
    reported_by_account_id UUID NOT NULL REFERENCES user_accounts(id),
    assigned_technician_employee_id UUID REFERENCES employees(id),
    status VARCHAR(20) NOT NULL DEFAULT 'REPORTED'
        CHECK (status IN ('REPORTED', 'ASSIGNED', 'IN_PROGRESS', 'CLOSED')),
    reported_at TIMESTAMPTZ NOT NULL,
    repair_started_at TIMESTAMPTZ,
    closed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_maintenance_machine_reference_nonblank CHECK (length(btrim(machine_reference)) > 0),
    CONSTRAINT ck_maintenance_problem_nonblank CHECK (length(btrim(problem_description)) > 0),
    CONSTRAINT ck_maintenance_assignment_state CHECK (
        (status = 'REPORTED' AND assigned_technician_employee_id IS NULL)
        OR (status IN ('ASSIGNED', 'IN_PROGRESS', 'CLOSED') AND assigned_technician_employee_id IS NOT NULL)
    ),
    CONSTRAINT ck_maintenance_repair_start_state CHECK (
        (status IN ('REPORTED', 'ASSIGNED') AND repair_started_at IS NULL AND closed_at IS NULL)
        OR (status = 'IN_PROGRESS' AND repair_started_at IS NOT NULL AND closed_at IS NULL)
        OR (status = 'CLOSED' AND repair_started_at IS NOT NULL AND closed_at IS NOT NULL)
    ),
    CONSTRAINT ck_maintenance_repair_time_order CHECK (
        (repair_started_at IS NULL OR repair_started_at >= reported_at)
        AND (closed_at IS NULL OR closed_at >= repair_started_at)
    )
);

CREATE INDEX ix_maintenance_breakdowns_status_reported
    ON maintenance_breakdowns (status, reported_at DESC);
CREATE INDEX ix_maintenance_breakdowns_machine_reported
    ON maintenance_breakdowns (machine_reference, reported_at DESC);
CREATE INDEX ix_maintenance_breakdowns_technician_status
    ON maintenance_breakdowns (assigned_technician_employee_id, status)
    WHERE assigned_technician_employee_id IS NOT NULL;

CREATE TABLE maintenance_breakdown_events (
    id UUID PRIMARY KEY,
    breakdown_id UUID NOT NULL REFERENCES maintenance_breakdowns(id),
    sequence_number INTEGER NOT NULL CHECK (sequence_number > 0),
    event_type VARCHAR(40) NOT NULL CHECK (event_type IN (
        'REPORTED', 'TECHNICIAN_ASSIGNED', 'REPAIR_STARTED',
        'MACHINE_TEST_FAILED', 'MACHINE_TEST_PASSED'
    )),
    actor_account_id UUID NOT NULL REFERENCES user_accounts(id),
    technician_employee_id UUID REFERENCES employees(id),
    note TEXT NOT NULL DEFAULT '',
    occurred_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT uq_maintenance_breakdown_event_sequence UNIQUE (breakdown_id, sequence_number),
    CONSTRAINT ck_maintenance_event_note_size CHECK (length(note) <= 10000)
);

CREATE INDEX ix_maintenance_events_breakdown_sequence
    ON maintenance_breakdown_events (breakdown_id, sequence_number);
CREATE INDEX ix_maintenance_events_actor_time
    ON maintenance_breakdown_events (actor_account_id, occurred_at DESC);
