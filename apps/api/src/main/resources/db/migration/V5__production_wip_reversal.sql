-- A correction is a new immutable movement linked to exactly one original movement.
ALTER TABLE production_corrugated_wip_movements
    ADD COLUMN reversal_of_movement_id UUID NULL
        REFERENCES production_corrugated_wip_movements(id);

CREATE UNIQUE INDEX uq_production_wip_single_reversal
    ON production_corrugated_wip_movements(reversal_of_movement_id)
    WHERE reversal_of_movement_id IS NOT NULL;

ALTER TABLE production_corrugated_wip_movements
    ADD CONSTRAINT ck_production_wip_reversal_link
    CHECK ((movement_type = 'REVERSAL') = (reversal_of_movement_id IS NOT NULL));
