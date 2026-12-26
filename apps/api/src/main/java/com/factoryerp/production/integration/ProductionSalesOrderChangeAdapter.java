package com.factoryerp.production.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import java.math.BigDecimal;
import com.factoryerp.integration.production.ProductionSalesOrderChangePort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.UUID;

/** Production-owned command adapter; Sales cannot edit Job Card production snapshots. */
@Service
public class ProductionSalesOrderChangeAdapter implements ProductionSalesOrderChangePort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public ProductionSalesOrderChangeAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void markSalesOrderAmended(UUID salesOrderId, String previousOrderNumber, String currentOrderNumber,
                                      int revisionNumber, BigDecimal amendedOrderQuantity, String changeReason, UUID actorId) {
        if (salesOrderId == null || previousOrderNumber == null || currentOrderNumber == null || revisionNumber < 1) {
            throw new IllegalArgumentException("A valid Sales Order and revision are required.");
        }
        if (amendedOrderQuantity == null || amendedOrderQuantity.signum() <= 0) {
            throw new IllegalArgumentException("Amended Sales Order quantity must be positive.");
        }
        BigDecimal plannedQuantity = jdbc.queryForObject("""
                SELECT COALESCE(SUM(planned_quantity), 0)
                FROM production_job_cards
                WHERE (sales_order_id = ?
                   OR (sales_order_id IS NULL AND lower(trim(sales_order_reference)) IN (lower(trim(?)), lower(trim(?)))))
                  AND status <> 'CANCELLED'
                  AND (sales_order_id IS NOT NULL OR upper(quantity_unit) = 'BOX')
                """, BigDecimal.class, salesOrderId, previousOrderNumber, currentOrderNumber);
        if (plannedQuantity != null && plannedQuantity.compareTo(amendedOrderQuantity) > 0) {
            throw new ConflictException("Sales Order quantity cannot be reduced below the " + plannedQuantity.toPlainString()
                    + " BOX already planned across non-cancelled Production Job Cards.");
        }

        List<JobLink> linkedJobs = jdbc.query("""
                SELECT id, job_card_number, sales_order_review_required, sales_order_revision_pending
                FROM production_job_cards
                WHERE sales_order_id = ?
                   OR (sales_order_id IS NULL AND lower(trim(sales_order_reference)) IN (lower(trim(?)), lower(trim(?))))
                ORDER BY created_at, id
                FOR UPDATE
                """, (rs, row) -> {
            Object pending = rs.getObject("sales_order_revision_pending");
            return new JobLink(rs.getObject("id", UUID.class), rs.getString("job_card_number"),
                    rs.getBoolean("sales_order_review_required"),
                    pending == null ? null : ((Number) pending).intValue());
        }, salesOrderId, previousOrderNumber, currentOrderNumber);

        for (JobLink job : linkedJobs) {
            jdbc.update("""
                    UPDATE production_job_cards
                    SET sales_order_review_required = TRUE,
                        sales_order_revision_pending = ?,
                        sales_order_reviewed_at = NULL,
                        sales_order_reviewed_by = NULL,
                        sales_order_review_note = NULL,
                        version = version + 1
                    WHERE id = ?
                    """, revisionNumber, job.id());
            audit.record(actorId, "SALES_ORDER_AMENDMENT_REVIEW_REQUIRED", "PRODUCTION_JOB_CARD",
                    job.id(), changeReason,
                    Map.of("jobCardNumber", job.jobCardNumber(),
                            "reviewRequired", job.reviewRequired(),
                            "pendingRevision", job.pendingRevision() == null ? 0 : job.pendingRevision()),
                    Map.of("jobCardNumber", job.jobCardNumber(),
                            "reviewRequired", true,
                            "pendingRevision", revisionNumber));
        }
    }

    private record JobLink(UUID id, String jobCardNumber, boolean reviewRequired, Integer pendingRevision) {}
}
