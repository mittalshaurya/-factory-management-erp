package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import com.factoryerp.integration.quality.WarehouseFinishedBoxQualityPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Component
public class WarehouseFinishedBoxQualityAdapter implements WarehouseFinishedBoxQualityPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public WarehouseFinishedBoxQualityAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional
    public void recordDisposition(UUID boxId, UUID qualityDecisionReference,
                                  FinishedBoxQualityDisposition disposition, UUID inspectorAccountId) {
        if (qualityDecisionReference == null || disposition == null || inspectorAccountId == null) {
            throw new IllegalArgumentException("Quality decision reference, disposition and inspector are required.");
        }
        List<BoxRow> rows = jdbc.query("""
                SELECT b.id, b.box_code, b.status, b.quality_decision_reference, b.cancellation_hold_id,
                       b.stock_movement_id, ba.item_id, ba.location_id, ba.batch_reference
                FROM warehouse_finished_boxes b
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                WHERE b.id = ?
                FOR UPDATE OF b, ba
                """, (rs, row) -> new BoxRow(
                rs.getObject("id", UUID.class), rs.getString("box_code"), rs.getString("status"),
                rs.getObject("quality_decision_reference", UUID.class),
                rs.getObject("cancellation_hold_id", UUID.class),
                rs.getObject("stock_movement_id", UUID.class),
                rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class),
                rs.getString("batch_reference")), boxId);
        if (rows.isEmpty()) throw new NotFoundException("Finished box was not found.");
        BoxRow box = rows.getFirst();
        if (box.cancellationHoldId() != null) {
            throw new ConflictException("Quality cannot release or disposition a finished box while its Sales Order cancellation hold is active.");
        }

        String targetStatus = switch (disposition) {
            case APPROVED -> "AVAILABLE";
            case HELD -> "HELD";
            case REJECTED -> "REJECTED";
        };
        if (targetStatus.equals(box.status()) && qualityDecisionReference.equals(box.qualityDecisionReference())) {
            return; // Idempotent retry of the same Quality decision.
        }
        if (!"PENDING_QUALITY".equals(box.status()) && !"HELD".equals(box.status())) {
            throw new ConflictException("A finished box with a final Quality outcome cannot be dispositioned again.");
        }

        UUID movementId = null;
        Instant decidedAt = Instant.now();
        if (disposition == FinishedBoxQualityDisposition.APPROVED) {
            movementId = UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO warehouse_stock_movements
                        (id, item_id, movement_type, quantity, destination_location_id,
                         source_system, source_record_id, idempotency_key, reason, actor_account_id)
                    VALUES (?, ?, 'INWARD', 1, ?, 'QUALITY_FINISHED_BOX', ?, ?, ?, ?)
                    """, movementId, box.itemId(), box.locationId(), boxId,
                    "finished-box:" + boxId + ":quality-accept",
                    "Quality clearance " + qualityDecisionReference, inspectorAccountId);
        }

        jdbc.update("""
                UPDATE warehouse_finished_boxes
                SET status = ?, quality_decision_reference = ?, quality_decided_by_account_id = ?,
                    quality_decided_at = ?, stock_movement_id = ?
                WHERE id = ?
                """, targetStatus, qualityDecisionReference, inspectorAccountId,
                Timestamp.from(decidedAt), movementId, boxId);

        refreshBatchStatus(boxId);
        audit.record(inspectorAccountId, "WAREHOUSE_FINISHED_BOX_QUALITY_DISPOSITION_RECORDED",
                "WAREHOUSE_FINISHED_BOX", boxId, null,
                Map.of("status", box.status()),
                Map.of("status", targetStatus, "qualityDecisionReference", qualityDecisionReference.toString(),
                        "batchReference", box.batchReference(),
                        "stockMovementId", movementId == null ? "" : movementId.toString()));
    }

    private void refreshBatchStatus(UUID boxId) {
        jdbc.update("""
                UPDATE warehouse_finished_box_batches batch
                SET status = CASE
                    WHEN counts.unresolved > 0 AND counts.available = 0 AND counts.rejected = 0
                        THEN 'PENDING_QUALITY'
                    WHEN counts.unresolved > 0 THEN 'PARTIALLY_CLEARED'
                    WHEN counts.available > 0 THEN 'CLEARED'
                    ELSE 'REJECTED'
                END
                FROM (
                    SELECT b.batch_id,
                           COUNT(*) FILTER (WHERE b.status IN ('PENDING_QUALITY', 'HELD')) AS unresolved,
                           COUNT(*) FILTER (WHERE b.status = 'AVAILABLE') AS available,
                           COUNT(*) FILTER (WHERE b.status = 'REJECTED') AS rejected
                    FROM warehouse_finished_boxes b
                    WHERE b.batch_id = (SELECT batch_id FROM warehouse_finished_boxes WHERE id = ?)
                    GROUP BY b.batch_id
                ) counts
                WHERE batch.id = counts.batch_id
                """, boxId);
    }

    private record BoxRow(UUID id, String boxCode, String status, UUID qualityDecisionReference,
                          UUID cancellationHoldId, UUID stockMovementId, UUID itemId, UUID locationId,
                          String batchReference) {}
}
