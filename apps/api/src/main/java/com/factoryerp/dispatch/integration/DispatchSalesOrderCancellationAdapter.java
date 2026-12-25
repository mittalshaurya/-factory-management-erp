package com.factoryerp.dispatch.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.dispatch.DispatchSalesOrderCancellationPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.UUID;

/** Dispatch retains the shipment's actual stage and loading evidence while blocking further execution. */
@Service
public class DispatchSalesOrderCancellationAdapter implements DispatchSalesOrderCancellationPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public DispatchSalesOrderCancellationAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public int placeCancellationHold(List<UUID> shipmentIds, UUID cancellationId, String reason, UUID actorId) {
        int held = 0;
        for (UUID shipmentId : shipmentIds) {
            List<ShipmentRow> rows = jdbc.query("""
                    SELECT id, dispatch_reference, status, cancellation_hold_id
                    FROM dispatch_shipments
                    WHERE id = ?
                    FOR UPDATE
                    """, (rs, row) -> new ShipmentRow(rs.getObject("id", UUID.class),
                    rs.getString("dispatch_reference"), rs.getString("status"),
                    rs.getObject("cancellation_hold_id", UUID.class)), shipmentId);
            if (rows.isEmpty()) continue;
            ShipmentRow shipment = rows.getFirst();
            if ("DISPATCH_COMPLETED".equals(shipment.status())) {
                throw new ConflictException("Sales Order cancellation is blocked because Dispatch " +
                        shipment.reference() + " has already exited the factory. Resolve its customer delivery/return first.");
            }
            if (shipment.holdId() != null && !cancellationId.equals(shipment.holdId())) {
                throw new ConflictException("Dispatch shipment " + shipment.reference() + " is already held by another cancellation.");
            }
            if (shipment.holdId() == null) {
                jdbc.update("""
                        UPDATE dispatch_shipments
                        SET cancellation_hold_id = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                        WHERE id = ?
                        """, cancellationId, shipmentId);
                audit.record(actorId, "DISPATCH_SHIPMENT_CANCELLATION_HOLD_PLACED",
                        "DISPATCH_SHIPMENT", shipmentId, reason,
                        Map.of("status", shipment.status()),
                        Map.of("status", shipment.status(), "cancellationHoldId", cancellationId.toString()));
                held++;
            }
        }
        return held;
    }

    private record ShipmentRow(UUID id, String reference, String status, UUID holdId) {}
}
