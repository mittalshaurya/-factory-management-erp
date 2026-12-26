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
    public DispatchHoldSnapshot placeCancellationHold(List<UUID> requestedShipmentIds,
            List<String> salesOrderNumbers, UUID cancellationId, String reason, UUID actorId) {
        if (salesOrderNumbers == null || salesOrderNumbers.isEmpty()) {
            throw new ConflictException("Sales Order number history is unavailable; linked Dispatch records cannot be identified safely.");
        }
        List<UUID> ids = requestedShipmentIds == null ? List.of() : requestedShipmentIds.stream().distinct().toList();
        String idPredicate = ids.isEmpty() ? "FALSE" : "id IN (" +
                String.join(", ", java.util.Collections.nCopies(ids.size(), "?")) + ")";
        String orderPredicate = "lower(trim(sales_order_reference)) IN (" +
                String.join(", ", java.util.Collections.nCopies(salesOrderNumbers.size(), "lower(trim(?))")) + ")";
        String sql = """
                SELECT id, dispatch_reference, status, cancellation_hold_id
                FROM dispatch_shipments
                WHERE (%s) OR (%s)
                ORDER BY id
                FOR UPDATE
                """.formatted(idPredicate, orderPredicate);
        List<Object> parameters = new java.util.ArrayList<>();
        parameters.addAll(ids);
        parameters.addAll(salesOrderNumbers);
        List<ShipmentRow> shipments = jdbc.query(sql, (rs, row) -> new ShipmentRow(
                rs.getObject("id", UUID.class), rs.getString("dispatch_reference"),
                rs.getString("status"), rs.getObject("cancellation_hold_id", UUID.class)),
                parameters.toArray());

        List<UUID> heldIds = new java.util.ArrayList<>();
        for (ShipmentRow shipment : shipments) {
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
                        """, cancellationId, shipment.id());
                audit.record(actorId, "DISPATCH_SHIPMENT_CANCELLATION_HOLD_PLACED",
                        "DISPATCH_SHIPMENT", shipment.id(), reason,
                        Map.of("status", shipment.status()),
                        Map.of("status", shipment.status(), "cancellationHoldId", cancellationId.toString()));
            }
            heldIds.add(shipment.id());
        }
        return new DispatchHoldSnapshot(List.copyOf(heldIds), heldIds.size());
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void resolveCancellation(UUID cancellationId, String reason, UUID actorId) {
        List<ShipmentRow> shipments = jdbc.query("""
                SELECT id, dispatch_reference, status, cancellation_hold_id
                FROM dispatch_shipments
                WHERE cancellation_hold_id = ?
                ORDER BY id
                FOR UPDATE
                """, (rs, row) -> new ShipmentRow(rs.getObject("id", UUID.class),
                rs.getString("dispatch_reference"), rs.getString("status"),
                rs.getObject("cancellation_hold_id", UUID.class)), cancellationId);
        for (ShipmentRow shipment : shipments) {
            if ("DISPATCH_COMPLETED".equals(shipment.status())) {
                throw new ConflictException("A factory-exited shipment cannot be cancelled by Production disposition.");
            }
            jdbc.update("""
                    UPDATE dispatch_shipments
                    SET status = 'CANCELLED', cancellation_hold_id = NULL,
                        sales_cancellation_reference = ?, updated_by = ?,
                        updated_at = CURRENT_TIMESTAMP, version = version + 1
                    WHERE id = ?
                    """, "SOC:" + cancellationId.toString().replace("-", ""), actorId, shipment.id());
            audit.record(actorId, "DISPATCH_SHIPMENT_CANCELLED_AFTER_SALES_ORDER_CANCELLATION",
                    "DISPATCH_SHIPMENT", shipment.id(), reason,
                    Map.of("status", shipment.status(), "cancellationHoldId", cancellationId.toString()),
                    Map.of("status", "CANCELLED", "salesCancellationId", cancellationId.toString()));
        }
    }

    private record ShipmentRow(UUID id, String reference, String status, UUID holdId) {}
}
