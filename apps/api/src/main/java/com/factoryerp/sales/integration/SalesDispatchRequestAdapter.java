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
    public Optional<DispatchRequestSnapshot> lockRequestByReferenceForDispatchMutation(String requestReference) {
        if (requestReference == null || requestReference.isBlank()) return Optional.empty();
        record RequestLockRef(UUID requestId, UUID salesOrderId) {}
        RequestLockRef reference = jdbc.query("""
                SELECT id, sales_order_id FROM sales_dispatch_requests WHERE request_reference = ?
                """, (rs, row) -> new RequestLockRef(rs.getObject("id", UUID.class),
                rs.getObject("sales_order_id", UUID.class)), requestReference).stream().findFirst().orElse(null);
        if (reference == null) return Optional.empty();
        // Match Sales cancellation/amendment lock order: Sales Order first, then its Dispatch Request.
        if (jdbc.query("SELECT id FROM sales_orders WHERE id = ? FOR UPDATE",
                (rs, row) -> rs.getObject(1, UUID.class), reference.salesOrderId()).isEmpty()) {
            return Optional.empty();
        }
        return jdbc.query(SELECT + " WHERE id = ? FOR UPDATE",
                (rs, row) -> map(rs.getObject("id", UUID.class), rs.getString("request_reference"),
                        rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                        rs.getString("customer_reference"), rs.getString("customer_name_snapshot"),
                        rs.getString("product_reference"), rs.getObject("box_specification_version_id", UUID.class),
                        rs.getBigDecimal("order_quantity"), rs.getBigDecimal("planned_shipment_quantity"),
                        rs.getString("quantity_unit_code"), rs.getString("status"),
                        rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference")),
                reference.requestId()).stream().findFirst();
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void recordDispatchQuantityAmended(UUID requestId, UUID dispatchShipmentId,
            java.math.BigDecimal previousQuantity, java.math.BigDecimal revisedQuantity,
            String reason, UUID actorId) {
        if (previousQuantity == null || revisedQuantity == null || revisedQuantity.signum() <= 0
                || revisedQuantity.stripTrailingZeros().scale() > 0 || reason == null || reason.isBlank()) {
            throw new IllegalArgumentException("A positive whole-box revised quantity and reason are required.");
        }
        record SalesOrderQuantity(UUID salesOrderId, java.math.BigDecimal orderQuantity) {}
        SalesOrderQuantity order = jdbc.query("""
                SELECT r.sales_order_id, so.order_quantity
                FROM sales_dispatch_requests r
                JOIN sales_orders so ON so.id = r.sales_order_id
                WHERE r.id = ? AND r.dispatch_shipment_id = ?
                  AND r.status = 'DISPATCH_CREATED' AND r.planned_shipment_quantity = ?
                FOR UPDATE OF r, so
                """, (rs, row) -> new SalesOrderQuantity(rs.getObject("sales_order_id", UUID.class),
                rs.getBigDecimal("order_quantity")), requestId, dispatchShipmentId, previousQuantity)
                .stream().findFirst()
                .orElseThrow(() -> new ConflictException("Sales Dispatch Request no longer matches the Dispatch shipment quantity snapshot."));
        java.math.BigDecimal otherPlanned = jdbc.queryForObject("""
                SELECT COALESCE(SUM(planned_shipment_quantity), 0)
                FROM sales_dispatch_requests
                WHERE sales_order_id = ? AND id <> ? AND status <> 'CANCELLED'
                """, java.math.BigDecimal.class, order.salesOrderId(), requestId);
        if (otherPlanned.add(revisedQuantity).compareTo(order.orderQuantity()) > 0) {
            throw new ConflictException("Revised shipment quantity would make Sales Dispatch Requests exceed the Sales Order quantity.");
        }
        int updated = jdbc.update("""
                UPDATE sales_dispatch_requests
                SET planned_shipment_quantity = ?, updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                    version = version + 1
                WHERE id = ? AND dispatch_shipment_id = ? AND status = 'DISPATCH_CREATED'
                  AND planned_shipment_quantity = ?
                """, revisedQuantity, actorId, requestId, dispatchShipmentId, previousQuantity);
        if (updated != 1) {
            throw new ConflictException("Sales Dispatch Request changed in another session; refresh and retry.");
        }
        audit.record(actorId, "SALES_DISPATCH_REQUEST_QUANTITY_AMENDED", "SALES_DISPATCH_REQUEST",
                requestId, reason, java.util.Map.of("plannedShipmentQuantity", previousQuantity.toPlainString()),
                java.util.Map.of("plannedShipmentQuantity", revisedQuantity.toPlainString(),
                        "dispatchShipmentId", dispatchShipmentId.toString(),
                        "approvalAuthority", "ADMIN"));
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
