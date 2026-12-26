INSERT INTO permissions(code,description) VALUES ('production:material:consume','Record actual raw-material consumption, wastage and unused-material reconciliation') ON CONFLICT (code) DO NOTHING;
INSERT INTO role_permissions(role_code,permission_code) SELECT role_code,'production:material:consume' FROM roles WHERE role_code IN ('ADMIN','PRODUCTION_MANAGER') ON CONFLICT DO NOTHING;
CREATE TABLE production_material_consumptions (
 id UUID PRIMARY KEY,
 job_card_id UUID NOT NULL REFERENCES production_job_cards(id) ON DELETE RESTRICT,
 issue_movement_id UUID NOT NULL UNIQUE REFERENCES warehouse_stock_movements(id) ON DELETE RESTRICT,
 item_id UUID NOT NULL REFERENCES items(id) ON DELETE RESTRICT,
 issued_quantity NUMERIC(20,6) NOT NULL CHECK(issued_quantity>0),
 consumed_quantity NUMERIC(20,6) NOT NULL CHECK(consumed_quantity>=0),
 wastage_quantity NUMERIC(20,6) NOT NULL CHECK(wastage_quantity>=0),
 returned_quantity NUMERIC(20,6) NOT NULL CHECK(returned_quantity>=0),
 warehouse_return_movement_id UUID UNIQUE,
 reason VARCHAR(500) NOT NULL,
 recorded_by UUID NOT NULL REFERENCES user_accounts(id) ON DELETE RESTRICT,
 recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK(consumed_quantity+wastage_quantity+returned_quantity=issued_quantity),
 CHECK((returned_quantity=0 AND warehouse_return_movement_id IS NULL) OR (returned_quantity>0 AND warehouse_return_movement_id IS NOT NULL))
);
CREATE INDEX ix_production_material_consumption_job_time ON production_material_consumptions(job_card_id,recorded_at,id);
CREATE INDEX ix_production_material_consumption_item ON production_material_consumptions(item_id,recorded_at DESC);
CREATE FUNCTION prevent_production_material_consumption_mutation() RETURNS trigger AS $$
BEGIN RAISE EXCEPTION 'Production material consumption reconciliations are immutable.'; END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_production_material_consumption_immutable BEFORE UPDATE OR DELETE ON production_material_consumptions FOR EACH ROW EXECUTE FUNCTION prevent_production_material_consumption_mutation();
SELECT erp_sync_register_table('public.production_material_consumptions'::regclass);
COMMENT ON TABLE production_material_consumptions IS 'Append-only reconciliation of each Warehouse Production material issue into consumed, wastage and returned quantities. Warehouse owns and posts the unused-material INWARD movement.';

COMMENT ON COLUMN production_material_consumptions.warehouse_return_movement_id IS 'Scalar reference to the Warehouse-owned return movement; intentionally no cross-module FK so one-way replication may apply same-transaction events in either order.';
