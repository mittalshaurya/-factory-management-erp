CREATE SEQUENCE employee_code_seq START WITH 1 INCREMENT BY 1;

CREATE TABLE departments (
    id UUID PRIMARY KEY,
    code VARCHAR(40) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO departments (id, code, name) VALUES
('10000000-0000-4000-8000-000000000001', 'SALES', 'Sales'),
('10000000-0000-4000-8000-000000000002', 'PURCHASES', 'Purchases'),
('10000000-0000-4000-8000-000000000003', 'WAREHOUSE', 'Warehouse'),
('10000000-0000-4000-8000-000000000004', 'PRODUCTION', 'Production'),
('10000000-0000-4000-8000-000000000005', 'QUALITY', 'Quality'),
('10000000-0000-4000-8000-000000000006', 'MAINTENANCE', 'Maintenance'),
('10000000-0000-4000-8000-000000000007', 'DISPATCH', 'Dispatch');

CREATE TABLE roles (
    code VARCHAR(40) PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);
INSERT INTO roles (code, name) VALUES ('ADMIN', 'Administrator'), ('EMPLOYEE', 'Employee');

CREATE TABLE permissions (
    code VARCHAR(80) PRIMARY KEY,
    description VARCHAR(200)
);
INSERT INTO permissions (code, description) VALUES
('employee:read', 'View employee directory and profiles'),
('employee:write', 'Create, update, archive and restore employees'),
('accounts:manage', 'Manage individual user accounts'),
('attendance:read', 'View attendance records'),
('attendance:write', 'Record and correct attendance'),
('wage:preview', 'View non-posting attendance-based wage previews'),
('qr:manage', 'Issue, view and revoke employee QR codes'),
('audit:read', 'View audit history');

CREATE TABLE role_permissions (
    role_code VARCHAR(40) NOT NULL REFERENCES roles(code),
    permission_code VARCHAR(80) NOT NULL REFERENCES permissions(code),
    PRIMARY KEY (role_code, permission_code)
);
INSERT INTO role_permissions(role_code, permission_code)
SELECT 'ADMIN', code FROM permissions;

CREATE TABLE employees (
    id UUID PRIMARY KEY,
    employee_code VARCHAR(24) NOT NULL UNIQUE,
    full_name VARCHAR(150) NOT NULL,
    address TEXT,
    phone VARCHAR(30),
    email VARCHAR(254),
    designation VARCHAR(100) NOT NULL,
    department_id UUID NOT NULL REFERENCES departments(id),
    joining_date DATE NOT NULL,
    employment_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
        CHECK (employment_status IN ('ACTIVE', 'INACTIVE', 'ARCHIVED')),
    archived_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE INDEX ix_employees_name ON employees (lower(full_name));
CREATE INDEX ix_employees_department_status ON employees (department_id, employment_status);

CREATE TABLE employee_daily_rates (
    id UUID PRIMARY KEY,
    employee_id UUID NOT NULL REFERENCES employees(id),
    daily_rate NUMERIC(12,2) NOT NULL CHECK (daily_rate > 0),
    effective_from DATE NOT NULL,
    effective_to DATE,
    CONSTRAINT ck_daily_rate_dates CHECK (effective_to IS NULL OR effective_to >= effective_from),
    CONSTRAINT uq_employee_daily_rate_start UNIQUE (employee_id, effective_from)
);
CREATE INDEX ix_daily_rate_employee_dates ON employee_daily_rates (employee_id, effective_from, effective_to);

CREATE TABLE user_accounts (
    id UUID PRIMARY KEY,
    employee_id UUID UNIQUE REFERENCES employees(id),
    role_code VARCHAR(40) NOT NULL REFERENCES roles(code),
    username VARCHAR(80) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    password_change_required BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at TIMESTAMPTZ,
    auth_version BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE UNIQUE INDEX uq_user_accounts_username_ci ON user_accounts (lower(username));
CREATE INDEX ix_user_accounts_role ON user_accounts (role_code, enabled);

CREATE TABLE attendance_records (
    id UUID PRIMARY KEY,
    employee_id UUID NOT NULL REFERENCES employees(id),
    attendance_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('PRESENT', 'ABSENT', 'PAID_LEAVE', 'HALF_DAY')),
    note VARCHAR(500),
    recorded_by UUID NOT NULL REFERENCES user_accounts(id),
    updated_by UUID NOT NULL REFERENCES user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_attendance_employee_date UNIQUE (employee_id, attendance_date)
);
CREATE INDEX ix_attendance_date ON attendance_records (attendance_date);
CREATE INDEX ix_attendance_employee_date ON attendance_records (employee_id, attendance_date);

CREATE TABLE employee_qr_codes (
    id UUID PRIMARY KEY,
    employee_id UUID NOT NULL REFERENCES employees(id),
    qr_payload VARCHAR(36) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    revoked_at TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_employee_active_qr ON employee_qr_codes (employee_id) WHERE revoked_at IS NULL;

CREATE TABLE audit_events (
    id UUID PRIMARY KEY,
    actor_account_id UUID REFERENCES user_accounts(id),
    action VARCHAR(80) NOT NULL,
    entity_type VARCHAR(80) NOT NULL,
    entity_id UUID NOT NULL,
    reason VARCHAR(500),
    before_data JSONB,
    after_data JSONB,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_audit_entity_time ON audit_events (entity_type, entity_id, occurred_at DESC);
CREATE INDEX ix_audit_actor_time ON audit_events (actor_account_id, occurred_at DESC);
