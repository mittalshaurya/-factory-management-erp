package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.quality.ProductionJobCardQualityLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class QualityProductionJobCardCompletionAdapter implements ProductionJobCardQualityLookup {
    private final JdbcTemplate jdbc;

    public QualityProductionJobCardCompletionAdapter(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    @Transactional(readOnly = true)
    public CompletionSnapshot findCompletionSnapshot(String jobCardReference) {
        if (jobCardReference == null || jobCardReference.isBlank()) {
            throw new IllegalArgumentException("Job Card reference is required.");
        }
        return jdbc.queryForObject("""
                SELECT COUNT(*) AS total_boxes,
                       COUNT(*) FILTER (WHERE latest.disposition = 'APPROVED') AS approved_boxes,
                       COUNT(*) FILTER (WHERE latest.disposition IS NULL) AS pending_boxes,
                       COUNT(*) FILTER (WHERE latest.disposition = 'HELD') AS held_boxes,
                       COUNT(*) FILTER (WHERE latest.disposition = 'REJECTED') AS rejected_boxes
                FROM warehouse_finished_box_batches batch
                JOIN warehouse_finished_boxes box ON box.batch_id = batch.id
                LEFT JOIN LATERAL (
                    SELECT inspection.disposition
                    FROM quality_finished_box_inspections inspection
                    WHERE inspection.warehouse_finished_box_id = box.id
                    ORDER BY inspection.inspected_at DESC, inspection.id DESC
                    LIMIT 1
                ) latest ON TRUE
                WHERE batch.production_job_card_reference = ?
                  AND box.customer_return_receipt_id IS NULL
                """, (rs, row) -> new CompletionSnapshot(
                rs.getLong("total_boxes"),
                rs.getLong("approved_boxes"),
                rs.getLong("pending_boxes"),
                rs.getLong("held_boxes"),
                rs.getLong("rejected_boxes")), jobCardReference);
    }
}