package com.factoryerp.sales.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.sales.SalesDispatchRequestPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Sales-owned adapter; Dispatch receives snapshots and reports shipment creation back to Sales. */
@Service
public class SalesDispatchRequestAdapter implements SalesDispatchRequestPort {
    private static final String SELECT = """
            SELECT id, request_reference, sales_order_id, sales_order_number_snapshot,
                   customer_reference, customer_name_snapshot, product_reference, box_specification_version_id, order_quantity,
                   planned_shipment_quantity, quantity_unit_code, status,
                   dispatch_shipment_id, dispatch_reference
            FROM sales_dispatch_requests
            """;

    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public SalesDispatchRequestAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(readOnly = true)
    public List<DispatchRequestSnapshot> listAssignedRequests() {
        return jdbc.query(SELECT + " WHERE status = 'ASSIGNED' ORDER BY created_at, id",
                (rs, row) -> map(rs.getObject("id", UUID.class), rs.getString("request_reference"),
                        rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                        rs.getString("customer_reference"), rs.getString("customer_name_snapshot"), rs.getString("product_reference"),
                        rs.getObject("box_specification_version_id", UUID.class),
                        rs.getBigDecimal("order_quantity"), rs.getBigDecimal("planned_shipment_quantity"),
                        rs.getString("quantity_unit_code"), rs.getString("status"),
                        rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference")));
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<DispatchRequestSnapshot> findRequest(UUID requestId) {
        if (requestId == null) return Optional.empty();
        return jdbc.query(SELECT + " WHERE id = ?",
                (rs, row) -> map(rs.getObject("id", UUID.class), rs.getString("request_reference"),
                        rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                        rs.getString("customer_reference"), rs.getString("customer_name_snapshot"),
                        rs.getString("product_reference"), rs.getObject("box_specification_version_id", UUID.class),
                        rs.getBigDecimal("order_quantity"), rs.getBigDecimal("planned_shipment_quantity"),
                        rs.getString("quantity_unit_code"), rs.getString("status"),
                        rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference")),
                requestId).stream().findFirst();
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void recordDispatchCreated(UUID requestId, UUID dispatchShipmentId, String dispatchReference, UUID actorId) {
        int updated = jdbc.update("""
                UPDATE sales_dispatch_requests
                SET status = 'DISPATCH_CREATED', dispatch_shipment_id = ?, dispatch_reference = ?,
                    updated_by = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ? AND status = 'ASSIGNED' AND dispatch_shipment_id IS NULL
                """, dispatchShipmentId, dispatchReference, actorId, requestId);
        if (updated != 1) {
            throw new ConflictException("This Sales Dispatch Request has already been assigned to a shipment or is no longer active.");
        }
        audit.record(actorId, "SALES_DISPATCH_REQUEST_HANDED_TO_DISPATCH", "SALES_DISPATCH_REQUEST",
                requestId, null, java.util.Map.of("status", "ASSIGNED"),
                java.util.Map.of("status", "DISPATCH_CREATED",
                        "dispatchShipmentId", dispatchShipmentId.toString(),
                        "dispatchReference", dispatchReference));
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void recordDispatchCancelled(UUID requestId, String cancellationReference, String reason, UUID actorId) {
        int updated = jdbc.update("""
                UPDATE sales_dispatch_requests
                SET status = 'CANCELLED', cancellation_reference = ?, cancellation_reason = ?,
                    cancelled_at = CURRENT_TIMESTAMP, cancelled_by = ?,
                    updated_by = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ? AND status = 'DISPATCH_CREATED' AND dispatch_shipment_id IS NOT NULL
                """, cancellationReference, reason, actorId, actorId, requestId);
        if (updated != 1) {
            throw new ConflictException("Sales Dispatch Request is not linked to an active Dispatch shipment.");
        }
        audit.record(actorId, "SALES_DISPATCH_REQUEST_CANCELLED", "SALES_DISPATCH_REQUEST",
                requestId, reason, java.util.Map.of("status", "DISPATCH_CREATED"),
                java.util.Map.of("status", "CANCELLED",
                        "cancellationReference", cancellationReference,
                        "reason", reason));
    }

    private static DispatchRequestSnapshot map(UUID id, String requestReference, UUID salesOrderId,
            String salesOrderNumber, String customerReference, String customerName, String productReference,
            UUID boxSpecificationVersionId, java.math.BigDecimal orderQuantity, java.math.BigDecimal plannedShipmentQuantity,
            String quantityUnitCode, String status, UUID dispatchShipmentId, String dispatchReference) {
        return new DispatchRequestSnapshot(id, requestReference, salesOrderId, salesOrderNumber,
                customerReference, customerName, productReference, boxSpecificationVersionId,
                orderQuantity, plannedShipmentQuantity, quantityUnitCode, status,
                dispatchShipmentId, dispatchReference);
    }
}
