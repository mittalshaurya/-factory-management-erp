package com.factoryerp.production.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.production.ProductionSalesOrderCancellationPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/** Production owns Job Card and WIP cancellation holds; no Sales table is written here. */
@Service
public class ProductionSalesOrderCancellationAdapter implements ProductionSalesOrderCancellationPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public ProductionSalesOrderCancellationAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public ProductionHoldSnapshot placeCancellationHold(UUID salesOrderId, List<String> salesOrderNumbers,
            UUID cancellationId, String reason, UUID actorId) {
        if (salesOrderNumbers == null || salesOrderNumbers.isEmpty()) {
            throw new ConflictException("Sales Order number history is unavailable; linked Production records cannot be identified safely.");
        }
        String legacyNumberSlots = String.join(", ", java.util.Collections.nCopies(salesOrderNumbers.size(), "lower(trim(?))"));
        String sql = """
                SELECT id, job_card_number, status
                FROM production_job_cards
                WHERE sales_order_id = ?
                   OR (sales_order_id IS NULL AND lower(trim(sales_order_reference)) IN (%s))
                ORDER BY created_at, id
                FOR UPDATE
                """.formatted(legacyNumberSlots);
        List<Object> parameters = new ArrayList<>();
        parameters.add(salesOrderId);
        parameters.addAll(salesOrderNumbers);
        List<JobRow> jobs = jdbc.query(sql, (rs, row) -> new JobRow(rs.getObject("id", UUID.class),
                rs.getString("job_card_number"), rs.getString("status")), parameters.toArray());
        if (jobs.isEmpty()) {
            throw new ConflictException("This Sales Order has no linked Production Job Cards; post-production cancellation is not applicable.");
        }

        boolean started = false;
        BigDecimal totalWip = BigDecimal.ZERO;
        List<JobCardSnapshot> snapshots = new ArrayList<>();
        for (JobRow job : jobs) {
            boolean hasStage = Boolean.TRUE.equals(jdbc.queryForObject("""
                    SELECT EXISTS (SELECT 1 FROM production_stage_records WHERE job_card_id = ?)
                    """, Boolean.class, job.id()));
            boolean hasWipMovement = Boolean.TRUE.equals(jdbc.queryForObject("""
                    SELECT EXISTS (SELECT 1 FROM production_corrugated_wip_movements WHERE job_card_id = ?)
                    """, Boolean.class, job.id()));
            if ("IN_PROGRESS".equals(job.status()) || "COMPLETED".equals(job.status()) || hasStage || hasWipMovement) {
                started = true;
            }
            BigDecimal wip = jdbc.query("""
                    SELECT available_quantity FROM production_corrugated_wip
                    WHERE job_card_id = ? FOR UPDATE
                    """, (rs, row) -> rs.getBigDecimal(1), job.id())
                    .stream().findFirst().orElse(BigDecimal.ZERO);
            totalWip = totalWip.add(wip);
            // Do not cancel or continue the Job Card automatically. Pause its
            // operational writes until the Production Manager chooses the
            // stop-or-buffer-stock disposition.
            jdbc.update("""
                    UPDATE production_job_cards
                    SET cancellation_hold_id = ?, version = version + 1
                    WHERE id = ?
                    """, cancellationId, job.id());
            jdbc.update("""
                    UPDATE production_corrugated_wip
                    SET cancellation_hold_id = ?
                    WHERE job_card_id = ?
                    """, cancellationId, job.id());
            audit.record(actorId, "PRODUCTION_JOB_CARD_CANCELLATION_HOLD_PLACED",
                    "PRODUCTION_JOB_CARD", job.id(), reason,
                    Map.of("status", job.status(), "availableWip", wip.toPlainString()),
                    Map.of("cancellationHoldId", cancellationId.toString(),
                            "status", job.status(),
                            "availableWipHeld", wip.toPlainString()));
            snapshots.add(new JobCardSnapshot(job.id(), job.number(), job.status(), wip));
        }
        return new ProductionHoldSnapshot(List.copyOf(snapshots), started, totalWip);
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void resolveCancellation(UUID cancellationId, String decision, String reason, UUID actorId) {
        if (!"STOP_AND_TRANSFER_TO_BUFFER".equals(decision)
                && !"CONTINUE_AS_BUFFER_STOCK".equals(decision)) {
            throw new ConflictException("Unsupported Production Manager cancellation decision.");
        }
        List<JobRow> jobs = jdbc.query("""
                SELECT id, job_card_number, status
                FROM production_job_cards
                WHERE cancellation_hold_id = ?
                ORDER BY created_at, id
                FOR UPDATE
                """, (rs, row) -> new JobRow(rs.getObject("id", UUID.class),
                rs.getString("job_card_number"), rs.getString("status")), cancellationId);
        if (jobs.isEmpty()) {
            throw new ConflictException("No Production Job Cards are awaiting this cancellation decision.");
        }

        boolean stop = "STOP_AND_TRANSFER_TO_BUFFER".equals(decision);
        for (JobRow job : jobs) {
            String nextStatus = stop && !"COMPLETED".equals(job.status()) ? "CANCELLED" : job.status();
            jdbc.update("""
                    UPDATE production_job_cards
                    SET status = ?, buffer_stock = TRUE, cancellation_hold_id = NULL,
                        version = version + 1
                    WHERE id = ?
                    """, nextStatus, job.id());
            audit.record(actorId, "PRODUCTION_CANCELLATION_DISPOSITION_APPLIED",
                    "PRODUCTION_JOB_CARD", job.id(), reason,
                    Map.of("status", job.status(), "bufferStock", false,
                            "cancellationHoldId", cancellationId.toString()),
                    Map.of("status", nextStatus, "bufferStock", true,
                            "cancellationDisposition", decision));
        }

        int wipRows = jdbc.update("""
                UPDATE production_corrugated_wip
                SET buffer_stock = TRUE, cancellation_hold_id = NULL, version = version + 1
                WHERE cancellation_hold_id = ?
                """, cancellationId);
        audit.record(actorId, "PRODUCTION_CANCELLATION_WIP_TRANSFERRED_TO_BUFFER",
                "SALES_ORDER_CANCELLATION", cancellationId, reason, null,
                Map.of("jobCards", jobs.size(), "wipBalances", wipRows,
                        "decision", decision));
    }

    private record JobRow(UUID id, String number, String status) {}
}
