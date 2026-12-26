ALTER TABLE purchase_order_lines
 ADD COLUMN unit_rate NUMERIC(20,6) CHECK(unit_rate IS NULL OR unit_rate>=0),
 ADD COLUMN currency_code CHAR(3) NOT NULL DEFAULT 'INR' CHECK(currency_code ~ '^[A-Z]{3}$');
ALTER TABLE production_material_consumptions
 ADD COLUMN unit_cost_base NUMERIC(20,6),
 ADD COLUMN currency_code CHAR(3),
 ADD COLUMN material_cost NUMERIC(20,6),
 ADD CONSTRAINT ck_production_material_cost_snapshot CHECK(
  (unit_cost_base IS NULL AND currency_code IS NULL AND material_cost IS NULL)
  OR (unit_cost_base IS NOT NULL AND currency_code ~ '^[A-Z]{3}$' AND material_cost IS NOT NULL AND unit_cost_base>=0 AND material_cost>=0)
 );
COMMENT ON COLUMN purchase_order_lines.unit_rate IS 'Optional procurement unit rate before tax/freight/landed-cost allocation; used only for operational material-cost estimates.';
COMMENT ON COLUMN production_material_consumptions.material_cost IS 'Snapshot estimate for consumed plus wastage quantity at original reel procurement rate converted to item base unit; excludes taxes, freight, labour and overhead.';
