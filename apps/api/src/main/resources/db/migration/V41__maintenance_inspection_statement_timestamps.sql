-- Use statement-time timestamps so successive inspections in one transaction remain ordered.
-- CURRENT_TIMESTAMP is fixed at transaction start and can make a later PASS tie an earlier FAIL.
ALTER TABLE maintenance_preventive_inspections
    ALTER COLUMN performed_at SET DEFAULT clock_timestamp();
