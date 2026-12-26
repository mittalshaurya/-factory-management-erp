package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.warehouse.WarehouseSalesOrderCancellationPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.UUID;

/** Warehouse owns the physical box and reservation holds; stock movements remain immutable. */
@Service
public class WarehouseSalesOrderCancellationAdapter implements WarehouseSalesOrderCancellationPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public WarehouseSalesOrderCancellationAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public WarehouseHoldSnapshot placeCancellationHold(UUID cancellationId, List<String> jobCardNumbers,
            List<UUID> dispatchShipmentIds, String reason, UUID actorId) {
        int boxes = 0;
        for (String jobNumber : jobCardNumbers) {
            boxes += jdbc.update("""
                    UPDATE warehouse_finished_boxes b
                    SET cancellation_hold_id = ?
                    FROM warehouse_finished_box_batches ba
                    WHERE ba.id = b.batch_id
                      AND ba.production_job_card_reference = ?
                      AND b.cancellation_hold_id IS NULL
                    """, cancellationId, jobNumber);
        }

        int reservations = 0;
        for (UUID dispatchId : dispatchShipmentIds) {
            reservations += jdbc.update("""
                    UPDATE warehouse_stock_reservations
                    SET cancellation_hold_id = ?
                    WHERE source_record_id = ?
                      AND source_system LIKE 'DSP:%'
                      AND status = 'ACTIVE'
                      AND cancellation_hold_id IS NULL
                    """, cancellationId, dispatchId);
        }

        // Finished boxes without a Dispatch reservation also leave aggregate
        // Warehouse availability. Use a reservation, never a fabricated move.
        List<HeldBox> unreservedBoxes = jdbc.query("""
                SELECT b.id, ba.item_id, ba.location_id
                FROM warehouse_finished_boxes b
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                WHERE b.cancellation_hold_id = ?
                  AND b.status = 'AVAILABLE'
                  AND b.stock_movement_id IS NOT NULL
                  AND NOT EXISTS (
                      SELECT 1 FROM warehouse_stock_reservations r
                      WHERE r.status = 'ACTIVE'
                        AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%'
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM warehouse_stock_reservations r
                      WHERE r.idempotency_key = 'sales-cancel-box:' || b.id::text
                  )
                FOR UPDATE OF b
                """, (rs, row) -> new HeldBox(rs.getObject("id", UUID.class),
                rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class)), cancellationId);
        for (HeldBox box : unreservedBoxes) {
            jdbc.update("""
                    INSERT INTO warehouse_stock_reservations
                        (id, item_id, location_id, reel_id, quantity, source_system,
                         source_record_id, idempotency_key, status, actor_account_id, cancellation_hold_id)
                    VALUES (?, ?, ?, NULL, 1, 'SALES_ORDER_CANCELLATION', ?, ?, 'ACTIVE', ?, ?)
                    """, UUID.randomUUID(), box.itemId(), box.locationId(), cancellationId,
                    "sales-cancel-box:" + box.id(), actorId, cancellationId);
            reservations++;
        }

        audit.record(actorId, "WAREHOUSE_SALES_ORDER_CANCELLATION_HOLDS_PLACED",
                "SALES_ORDER_CANCELLATION", cancellationId, reason, null,
                Map.of("finishedBoxesHeld", boxes, "reservationsHeld", reservations,
                        "dispatchShipmentCount", dispatchShipmentIds.size(),
                        "jobCardCount", jobCardNumbers.size()));
        return new WarehouseHoldSnapshot(boxes, reservations);
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void resolveCancellation(UUID cancellationId, String reason, UUID actorId) {
        int boxesReleased = jdbc.update("""
                UPDATE warehouse_finished_boxes
                SET cancellation_hold_id = NULL
                WHERE cancellation_hold_id = ?
                """, cancellationId);
        int reservationsReleased = jdbc.update("""
                UPDATE warehouse_stock_reservations
                SET status = CASE WHEN status = 'ACTIVE' THEN 'RELEASED' ELSE status END,
                    resolved_at = CASE WHEN status = 'ACTIVE' THEN CURRENT_TIMESTAMP ELSE resolved_at END,
                    cancellation_hold_id = NULL
                WHERE cancellation_hold_id = ?
                """, cancellationId);
        audit.record(actorId, "WAREHOUSE_CANCELLATION_STOCK_TRANSFERRED_TO_BUFFER",
                "SALES_ORDER_CANCELLATION", cancellationId, reason, null,
                Map.of("finishedBoxIdentitiesReleased", boxesReleased,
                        "reservationsReleased", reservationsReleased));
    }

    private record HeldBox(UUID id, UUID itemId, UUID locationId) {}
}
