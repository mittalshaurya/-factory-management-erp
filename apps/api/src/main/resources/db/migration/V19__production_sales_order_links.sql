-- Add authoritative scalar references from Production Job Cards to Sales-owned records.
-- Deliberately no cross-module foreign keys: Sales remains the owner of its records.
-- Existing Job Cards keep their historical string references and remain unbackfilled.
ALTER TABLE production_job_cards
    ADD COLUMN sales_order_id UUID,
    ADD COLUMN sales_box_specification_version_id UUID;

ALTER TABLE production_job_cards
    ADD CONSTRAINT ck_production_job_sales_link_pair CHECK (
        (sales_order_id IS NULL AND sales_box_specification_version_id IS NULL)
        OR (sales_order_id IS NOT NULL AND sales_box_specification_version_id IS NOT NULL)
    );

CREATE INDEX ix_production_job_sales_order_id
    ON production_job_cards (sales_order_id)
    WHERE sales_order_id IS NOT NULL;
