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
                      AND status = 'ACTIVE'
                      AND cancellation_hold_id IS NULL
                    """, cancellationId, dispatchId);
        }
        audit.record(actorId, "WAREHOUSE_SALES_ORDER_CANCELLATION_HOLDS_PLACED",
                "SALES_ORDER_CANCELLATION", cancellationId, reason, null,
                Map.of("finishedBoxesHeld", boxes, "reservationsHeld", reservations,
                        "dispatchShipmentCount", dispatchShipmentIds.size(),
                        "jobCardCount", jobCardNumbers.size()));
        return new WarehouseHoldSnapshot(boxes, reservations);
    }
}
