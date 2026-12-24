-- Quality Management module schema.
-- Additive only: preserves V1 Employee/User tables and does not introduce
-- foreign keys to unfinished Production, Job Card, Warehouse, Stock or Sales modules.

INSERT INTO permissions (code, description) VALUES
('quality:read', 'View Quality forms, reports, instruments and special-attention cases'),
('quality:report', 'Create and submit Quality inspection reports'),
('quality:special-attention:review', 'Record secondary inspection and review special-attention outcomes'),
('quality:instruments:manage', 'Manage instruments and calibration records');

INSERT INTO roles (code, name)
VALUES ('QUALITY_INSPECTOR', 'Quality Inspector');

INSERT INTO role_permissions (role_code, permission_code)
VALUES ('QUALITY_INSPECTOR', 'quality:read'),
       ('QUALITY_INSPECTOR', 'quality:report');

-- Admin retains the existing system-wide authority. Inspector permission
-- assignment is intentionally not broadened to all EMPLOYEE accounts here.
INSERT INTO role_permissions (role_code, permission_code)
SELECT 'ADMIN', code
FROM permissions
WHERE code IN (
    'quality:read',
    'quality:report',
    'quality:special-attention:review',
    'quality:instruments:manage'
);

CREATE TABLE quality_reports (
    id UUID PRIMARY KEY,
    form_type VARCHAR(60) NOT NULL
        CHECK (form_type IN (
            'BOARD_LINE_INSPECTION',
            'JALI_INSPECTION',
            'PRINTING_FOLDER_GLUER_INSPECTION',
            'FOLDER_GLUER_INSPECTION'
        )),
    report_date DATE NOT NULL,
    job_card_reference VARCHAR(100) NOT NULL,
    job_name VARCHAR(200),
    batch_reference VARCHAR(100),
    shift_label VARCHAR(40),
    report_time VARCHAR(40),
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id),
    header_data JSONB NOT NULL DEFAULT '{}'::jsonb,
    status VARCHAR(20) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'SUBMITTED', 'FLAGGED', 'WITHDRAWN')),
    submitted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_quality_report_submitted_time
        CHECK (status NOT IN ('SUBMITTED', 'FLAGGED') OR submitted_at IS NOT NULL)
);

CREATE INDEX ix_quality_reports_date ON quality_reports (report_date DESC, created_at DESC);
CREATE INDEX ix_quality_reports_job_ref ON quality_reports (job_card_reference, report_date DESC);
CREATE INDEX ix_quality_reports_status_date ON quality_reports (status, report_date DESC);
CREATE INDEX ix_quality_reports_inspector ON quality_reports (inspector_account_id, report_date DESC);

-- Keep all five observations independently. Numeric values are optional because
-- many factory checks are visual/textual. Tolerances are snapshots, not a
-- centrally invented acceptance threshold.
CREATE TABLE quality_observations (
    id UUID PRIMARY KEY,
    report_id UUID NOT NULL REFERENCES quality_reports(id) ON DELETE CASCADE,
    parameter_code VARCHAR(100) NOT NULL,
    parameter_label VARCHAR(200) NOT NULL,
    observation_slot SMALLINT NOT NULL CHECK (observation_slot BETWEEN 1 AND 5),
    value_text TEXT,
    value_numeric NUMERIC(18, 6),
    source_specification VARCHAR(200),
    test_method VARCHAR(120),
    deviation_status VARCHAR(20) NOT NULL DEFAULT 'NOT_ASSESSED'
        CHECK (deviation_status IN ('NOT_ASSESSED', 'PASS', 'FAIL', 'NOT_APPLICABLE')),
    deviation_note VARCHAR(500),
    observed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_quality_observation_slot UNIQUE (report_id, parameter_code, observation_slot),
    CONSTRAINT ck_quality_observation_value CHECK (value_text IS NOT NULL OR value_numeric IS NOT NULL
        OR deviation_status = 'NOT_APPLICABLE')
);
CREATE INDEX ix_quality_observations_report ON quality_observations (report_id, parameter_code, observation_slot);
CREATE INDEX ix_quality_observations_fail ON quality_observations (deviation_status) WHERE deviation_status = 'FAIL';

-- Glue Inspection is a separate hourly/time-series form, not a five-sample
-- production inspection report. Units remain unspecified where the source form
-- does not provide them.
CREATE TABLE glue_inspection_reports (
    id UUID PRIMARY KEY,
    report_date DATE NOT NULL,
    prepared_by_account_id UUID NOT NULL REFERENCES user_accounts(id),
    authorised_by_label VARCHAR(150),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_glue_inspection_date ON glue_inspection_reports (report_date DESC);

CREATE TABLE glue_inspection_entries (
    id UUID PRIMARY KEY,
    glue_report_id UUID NOT NULL REFERENCES glue_inspection_reports(id) ON DELETE CASCADE,
    row_number SMALLINT NOT NULL CHECK (row_number BETWEEN 1 AND 12),
    time_label VARCHAR(40) NOT NULL,
    starch_value TEXT,
    castic_value TEXT,
    borex_value TEXT,
    water_value TEXT,
    tank_viscosity TEXT,
    jel_point_value TEXT,
    tank_temperature TEXT,
    corrugation_viscosity TEXT,
    panel_temperature TEXT,
    item_name TEXT,
    production_value TEXT,
    CONSTRAINT uq_glue_entry_row UNIQUE (glue_report_id, row_number)
);
CREATE INDEX ix_glue_entries_report ON glue_inspection_entries (glue_report_id, row_number);

CREATE TABLE quality_instruments (
    id UUID PRIMARY KEY,
    instrument_name VARCHAR(160) NOT NULL,
    manufacturer VARCHAR(160),
    instrument_location VARCHAR(200),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0
);
CREATE INDEX ix_quality_instruments_name ON quality_instruments (lower(instrument_name));
CREATE INDEX ix_quality_instruments_active ON quality_instruments (active, instrument_location);

CREATE TABLE instrument_calibrations (
    id UUID PRIMARY KEY,
    instrument_id UUID NOT NULL REFERENCES quality_instruments(id),
    certificate_number VARCHAR(120) NOT NULL UNIQUE,
    calibration_date DATE NOT NULL,
    due_date DATE NOT NULL,
    review_date DATE,
    reviewed_by_account_id UUID REFERENCES user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_instrument_calibration_dates CHECK (due_date >= calibration_date),
    CONSTRAINT ck_instrument_review_date CHECK (review_date IS NULL OR review_date >= calibration_date)
);
CREATE INDEX ix_instrument_calibrations_due ON instrument_calibrations (due_date, instrument_id);
CREATE INDEX ix_instrument_calibrations_history ON instrument_calibrations (instrument_id, calibration_date DESC);

-- One case represents one flagged job-level report. The affected quantity
-- fields are references only until the Production/Stock modules are integrated.
CREATE TABLE quality_special_attention_cases (
    id UUID PRIMARY KEY,
    report_id UUID NOT NULL UNIQUE REFERENCES quality_reports(id),
    flagged_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    flagged_reason VARCHAR(1000) NOT NULL,
    affected_quantity NUMERIC(18, 3),
    affected_quantity_reference VARCHAR(160),
    status VARCHAR(32) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'SECONDARY_RECORDED', 'PASSED', 'FAILED', 'UNATTENDED')),
    outcome_reason VARCHAR(1000),
    closed_at TIMESTAMPTZ,
    created_by_account_id UUID NOT NULL REFERENCES user_accounts(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_quality_case_quantity CHECK (affected_quantity IS NULL OR affected_quantity >= 0),
    CONSTRAINT ck_quality_case_closed CHECK (
        (status IN ('PASSED', 'FAILED', 'UNATTENDED') AND closed_at IS NOT NULL AND outcome_reason IS NOT NULL)
        OR (status IN ('OPEN', 'SECONDARY_RECORDED') AND closed_at IS NULL)
    )
);
CREATE INDEX ix_quality_cases_status_date ON quality_special_attention_cases (status, flagged_at DESC);
CREATE INDEX ix_quality_cases_monthly ON quality_special_attention_cases (flagged_at DESC, status);

CREATE TABLE quality_secondary_inspections (
    id UUID PRIMARY KEY,
    case_id UUID NOT NULL REFERENCES quality_special_attention_cases(id),
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id),
    inspected_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    report_details JSONB NOT NULL,
    inspector_decision VARCHAR(32) NOT NULL
        CHECK (inspector_decision IN ('RECOMMEND_PASS', 'RECOMMEND_FAIL', 'FURTHER_REVIEW')),
    decision_reason VARCHAR(1000) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_quality_secondary_case_time ON quality_secondary_inspections (case_id, inspected_at DESC);

CREATE TABLE quality_admin_reviews (
    id UUID PRIMARY KEY,
    case_id UUID NOT NULL REFERENCES quality_special_attention_cases(id),
    admin_account_id UUID NOT NULL REFERENCES user_accounts(id),
    secondary_inspection_id UUID REFERENCES quality_secondary_inspections(id),
    action VARCHAR(32) NOT NULL CHECK (action IN ('ACCEPT_PASS', 'ACCEPT_FAIL', 'OVERRIDE_PASS', 'OVERRIDE_FAIL', 'RETURN_FOR_REVIEW', 'MARK_UNATTENDED')),
    reason VARCHAR(1000) NOT NULL,
    previous_status VARCHAR(32) NOT NULL,
    resulting_status VARCHAR(32) NOT NULL,
    reviewed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_quality_admin_reviews_case_time ON quality_admin_reviews (case_id, reviewed_at DESC);
CREATE INDEX ix_quality_admin_reviews_admin_time ON quality_admin_reviews (admin_account_id, reviewed_at DESC);

COMMENT ON TABLE quality_reports IS 'Job-level factory inspection reports; job card is an external reference until module integration.';
COMMENT ON TABLE quality_observations IS 'Independent observation slots 1-5 per parameter; numeric and textual checks are both supported.';
COMMENT ON TABLE quality_special_attention_cases IS 'Monthly follow-up source for flagged, passed, failed and unattended job cases.';
COMMENT ON TABLE instrument_calibrations IS 'Historical calibration certificates and due dates; no automatic overdue blocking is implied.';
