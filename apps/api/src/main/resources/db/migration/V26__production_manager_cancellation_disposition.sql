-- Production Manager disposition after Sales Order cancellation.
-- Existing WIP/finished goods are moved to general buffer-stock treatment;
-- the cancelled Sales Order is never an allocation target again.

INSERT INTO roles(code, name)
VALUES ('PRODUCTION_MANAGER', 'Production Manager')
ON CONFLICT (code) DO NOTHING;

INSERT INTO permissions(code, description)
VALUES ('production:sales-order-cancellation:decide',
        'Choose whether Production stops or continues as general buffer stock after Sales Order cancellation'),
       ('production:wip:buffer-transfer',
        'Transfer eligible buffer Corrugated WIP between Production Job Cards')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions(role_code, permission_code)
VALUES ('PRODUCTION_MANAGER', 'production:read'),
       ('PRODUCTION_MANAGER', 'production:sales-order-cancellation:decide'),
       ('PRODUCTION_MANAGER', 'production:wip:buffer-transfer')
ON CONFLICT DO NOTHING;

ALTER TABLE production_job_cards
    ADD COLUMN buffer_stock BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE production_corrugated_wip
    ADD COLUMN buffer_stock BOOLEAN NOT NULL DEFAULT FALSE;

-- The cancellation evidence row remains immutable. The Production Manager's
-- decision is a separate append-only event with its own actor and timestamp.
CREATE TABLE sales_order_cancellation_production_decisions (
    id UUID PRIMARY KEY,
    cancellation_id UUID NOT NULL UNIQUE
        REFERENCES sales_order_cancellations(id) ON DELETE RESTRICT,
    decision VARCHAR(40) NOT NULL
        CHECK (decision IN ('STOP_AND_TRANSFER_TO_BUFFER', 'CONTINUE_AS_BUFFER_STOCK')),
    decision_note VARCHAR(500) NOT NULL,
    decided_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
    decided_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_sales_cancellation_production_decision_time
    ON sales_order_cancellation_production_decisions(decided_at DESC);

CREATE FUNCTION prevent_sales_cancellation_production_decision_mutation() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'Production Manager cancellation decisions are immutable.';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_sales_cancellation_production_decision_immutable
    BEFORE UPDATE OR DELETE ON sales_order_cancellation_production_decisions
    FOR EACH ROW EXECUTE FUNCTION prevent_sales_cancellation_production_decision_mutation();
