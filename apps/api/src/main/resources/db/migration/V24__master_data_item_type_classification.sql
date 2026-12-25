-- Controlled item classification shared by Warehouse and Maintenance.
-- Existing free-text category values are preserved and are NOT guessed into item types.
ALTER TABLE items
    ADD COLUMN item_type VARCHAR(24);

ALTER TABLE items
    ADD CONSTRAINT ck_items_item_type
    CHECK (item_type IS NULL OR item_type IN ('RAW_MATERIAL', 'FINISHED_GOOD', 'SPARE_PART'));

CREATE INDEX ix_items_item_type_active
    ON items (item_type, active);
