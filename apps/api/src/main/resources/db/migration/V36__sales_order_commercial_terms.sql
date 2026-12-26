CREATE TABLE sales_order_commercial_terms (
 id UUID PRIMARY KEY,
 sales_order_id UUID NOT NULL REFERENCES sales_orders(id) ON DELETE RESTRICT,
 terms_revision INTEGER NOT NULL CHECK(terms_revision>0),
 sales_order_revision INTEGER NOT NULL CHECK(sales_order_revision>0),
 quantity_snapshot NUMERIC(14,3) NOT NULL CHECK(quantity_snapshot>0),
 quantity_unit_code VARCHAR(20) NOT NULL,
 unit_rate NUMERIC(20,6) NOT NULL CHECK(unit_rate>=0),
 currency_code CHAR(3) NOT NULL CHECK(currency_code ~ '^[A-Z]{3}$'),
 order_value NUMERIC(24,6) NOT NULL CHECK(order_value>=0),
 change_reason VARCHAR(500) NOT NULL,
 recorded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT uq_sales_order_commercial_terms_revision UNIQUE(sales_order_id,terms_revision)
);
CREATE INDEX ix_sales_order_commercial_terms_history ON sales_order_commercial_terms(sales_order_id,terms_revision DESC);
CREATE FUNCTION prevent_sales_order_commercial_terms_mutation() RETURNS trigger AS $$
BEGIN RAISE EXCEPTION 'Sales Order commercial terms are immutable; append a new terms revision.'; END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_sales_order_commercial_terms_immutable BEFORE UPDATE OR DELETE ON sales_order_commercial_terms FOR EACH ROW EXECUTE FUNCTION prevent_sales_order_commercial_terms_mutation();
SELECT erp_sync_register_table('public.sales_order_commercial_terms'::regclass);
COMMENT ON TABLE sales_order_commercial_terms IS 'Append-only pre-tax Sales Order unit-rate/value snapshots. This is commercial management data, not an invoice, tax or accounting ledger.';
