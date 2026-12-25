-- Sales amendments must flag every linked Production Job Card for review.
-- The original Job Card specification snapshot and revision-at-creation are retained.
ALTER TABLE production_job_cards
    ADD COLUMN sales_order_revision_at_creation INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN sales_order_reviewed_revision INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN sales_order_revision_pending INTEGER,
    ADD COLUMN sales_order_review_required BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN sales_order_reviewed_at TIMESTAMPTZ,
    ADD COLUMN sales_order_reviewed_by UUID REFERENCES user_accounts(id) ON DELETE RESTRICT,
    ADD COLUMN sales_order_review_note VARCHAR(500);

ALTER TABLE production_job_cards
    ADD CONSTRAINT ck_production_job_sales_review_revision CHECK (
        sales_order_revision_at_creation >= 0
        AND sales_order_reviewed_revision >= 0
        AND (sales_order_revision_pending IS NULL OR sales_order_revision_pending > 0)
        AND (sales_order_review_required = (sales_order_revision_pending IS NOT NULL))
    );

CREATE INDEX ix_production_job_sales_review_required
    ON production_job_cards (sales_order_review_required)
    WHERE sales_order_review_required = TRUE;
