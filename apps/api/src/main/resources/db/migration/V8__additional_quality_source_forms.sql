-- Additional source-faithful Quality forms supplied on 2026-12-22.
-- Dedicated structures preserve PDI checklist/defect counts and incoming
-- kraft-paper reel rows without forcing either into five-sample Job Card reports.

CREATE TABLE quality_pdi_reports (
    id UUID PRIMARY KEY,
    report_date DATE NOT NULL,
    customer_name VARCHAR(200),
    product_name VARCHAR(200),
    production_date DATE,
    dispatch_date DATE,
    invoice_number VARCHAR(100),
    truck_number VARCHAR(100),
    box_checks JSONB NOT NULL DEFAULT '{}'::jsonb,
    vehicle_checks JSONB NOT NULL DEFAULT '{}'::jsonb,
    defect_counts JSONB NOT NULL DEFAULT '{}'::jsonb,
    checker_account_id UUID NOT NULL REFERENCES user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_quality_pdi_date ON quality_pdi_reports (report_date DESC, created_at DESC);
CREATE INDEX ix_quality_pdi_truck ON quality_pdi_reports (truck_number, report_date DESC);
CREATE INDEX ix_quality_pdi_invoice ON quality_pdi_reports (invoice_number, report_date DESC);

CREATE TABLE incoming_kraft_paper_reports (
    id UUID PRIMARY KEY,
    report_date DATE NOT NULL,
    mill_name VARCHAR(200),
    invoice_packing_slip VARCHAR(120),
    received_date DATE,
    mentioned_gsm VARCHAR(40),
    mentioned_bf VARCHAR(40),
    average_gsm VARCHAR(40),
    cobb_value VARCHAR(40),
    rct_value VARCHAR(40),
    ash_percentage VARCHAR(40),
    inspector_account_id UUID NOT NULL REFERENCES user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_incoming_kraft_date ON incoming_kraft_paper_reports (report_date DESC, created_at DESC);
CREATE INDEX ix_incoming_kraft_mill ON incoming_kraft_paper_reports (mill_name, report_date DESC);

CREATE TABLE incoming_kraft_paper_reels (
    id UUID PRIMARY KEY,
    report_id UUID NOT NULL REFERENCES incoming_kraft_paper_reports(id) ON DELETE CASCADE,
    row_number SMALLINT NOT NULL CHECK (row_number BETWEEN 1 AND 200),
    reel_number VARCHAR(80),
    size_inch VARCHAR(40),
    weight_kg VARCHAR(40),
    actual_gsm VARCHAR(40),
    actual_bf VARCHAR(40),
    CONSTRAINT uq_incoming_kraft_reel_row UNIQUE (report_id, row_number)
);
CREATE INDEX ix_incoming_kraft_reels_report ON incoming_kraft_paper_reels (report_id, row_number);

COMMENT ON TABLE quality_pdi_reports IS 'Quality-owned pre-dispatch box and vehicle inspection. Dispatch execution remains outside Quality.';
COMMENT ON TABLE incoming_kraft_paper_reports IS 'Quality inspection of incoming kraft paper; Purchase receipt and Warehouse stock remain outside Quality.';
COMMENT ON TABLE incoming_kraft_paper_reels IS 'Variable reel-level observations as printed on the incoming kraft paper form.';
