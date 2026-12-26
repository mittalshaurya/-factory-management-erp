package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.dispatch.DispatchSalesOrderCancellationPort;
import com.factoryerp.integration.production.ProductionSalesOrderCancellationPort;
import com.factoryerp.integration.warehouse.WarehouseSalesOrderCancellationPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Coordinates a Sales-owned cancellation record with module-owned operational holds.
 * Every participant joins the same database transaction; no stock movement is rewritten.
 */
@Service
public class SalesOrderCancellationService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final JsonMapper json;
    private final ProductionSalesOrderCancellationPort production;
    private final WarehouseSalesOrderCancellationPort warehouse;
    private final DispatchSalesOrderCancellationPort dispatch;

    public SalesOrderCancellationService(JdbcTemplate jdbc, AuditService audit, JsonMapper json,
            ProductionSalesOrderCancellationPort production,
            WarehouseSalesOrderCancellationPort warehouse,
            DispatchSalesOrderCancellationPort dispatch) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.json = json;
        this.production = production;
        this.warehouse = warehouse;
        this.dispatch = dispatch;
    }

    @Transactional
    public CancellationView cancelSalesOrder(UUID salesOrderId, String reason, UUID actorId) {
        String cleanReason = required(reason, 500, "Sales Order cancellation reason");
        OrderRow order = jdbc.query("""
                SELECT sales_order_number, status
                FROM sales_orders
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new OrderRow(rs.getString("sales_order_number"),
                rs.getString("status")), salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if ("CLOSED".equalsIgnoreCase(order.status()) || "CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A closed or already-cancelled Sales Order cannot be cancelled.");
        }
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_customer_returns cr
                WHERE cr.sales_order_id = ?
                  AND NOT EXISTS (
                      SELECT 1 FROM sales_customer_return_resolutions rr
                      WHERE rr.sales_customer_return_id = cr.id
                  )
                """, Long.class, salesOrderId) > 0) {
            throw new ConflictException("Resolve every customer return through Warehouse, Quality and Admin before cancelling this Sales Order.");
        }
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_order_cancellations WHERE sales_order_id = ?
                """, Long.class, salesOrderId) > 0) {
            throw new ConflictException("A cancellation record already exists for this Sales Order.");
        }

        List<UUID> dispatchIds = jdbc.query("""
                SELECT dispatch_shipment_id
                FROM sales_dispatch_requests
                WHERE sales_order_id = ? AND dispatch_shipment_id IS NOT NULL
                ORDER BY created_at, id
                FOR UPDATE
                """, (rs, row) -> rs.getObject(1, UUID.class), salesOrderId);

        List<String> salesOrderNumbers = jdbc.query("""
                SELECT sales_order_number FROM sales_orders WHERE id = ?
                UNION
                SELECT snapshot ->> 'salesOrderNumber'
                FROM sales_order_versions
                WHERE sales_order_id = ? AND jsonb_exists(snapshot, 'salesOrderNumber')
                """, (rs, row) -> rs.getString(1), salesOrderId, salesOrderId);

        UUID cancellationId = UUID.randomUUID();

        // Dispatch preflights and locks shipments first. Factory-exited shipments
        // cannot be pulled back into the factory by a Sales status change.
        DispatchSalesOrderCancellationPort.DispatchHoldSnapshot dispatchHold =
                dispatch.placeCancellationHold(dispatchIds, salesOrderNumbers, cancellationId, cleanReason, actorId);
        int dispatchCount = dispatchHold.shipmentCount();

        ProductionSalesOrderCancellationPort.ProductionHoldSnapshot productionHold =
                production.placeCancellationHold(salesOrderId, salesOrderNumbers, cancellationId, cleanReason, actorId);
        List<String> jobNumbers = productionHold.jobCards().stream()
                .map(ProductionSalesOrderCancellationPort.JobCardSnapshot::jobCardNumber).toList();
        WarehouseSalesOrderCancellationPort.WarehouseHoldSnapshot warehouseHold =
                warehouse.placeCancellationHold(cancellationId, jobNumbers, dispatchHold.shipmentIds(), cleanReason, actorId);

        boolean productionDecisionRequired = !productionHold.jobCards().isEmpty();
        if (!productionDecisionRequired) {
            // No Job Card means no Production work exists to stop or continue.
            // Cancel any pre-exit Dispatch shipment and release its Warehouse reservation immediately.
            dispatch.resolveCancellation(cancellationId, cleanReason, actorId);
            warehouse.resolveCancellation(cancellationId, cleanReason, actorId);
        }

        Map<String, Object> evidence = new LinkedHashMap<>();
        evidence.put("jobCards", productionHold.jobCards().stream().map(job -> Map.of(
                "jobCardId", job.id().toString(),
                "jobCardNumber", job.jobCardNumber(),
                "priorStatus", job.priorStatus(),
                "availableWipHeld", job.availableWip().toPlainString())).toList());
        evidence.put("dispatchShipmentIds", dispatchHold.shipmentIds().stream().map(UUID::toString).toList());
        evidence.put("dispatchShipmentsHeld", dispatchCount);
        evidence.put("finishedBoxesHeld", warehouseHold.finishedBoxesHeld());
        evidence.put("reservationsHeld", warehouseHold.reservationsHeld());
        evidence.put("availableWipHeld", productionHold.totalAvailableWip().toPlainString());
        String evidenceJson;
        try {
            evidenceJson = json.writeValueAsString(evidence);
        } catch (JacksonException ex) {
            throw new IllegalStateException("Cancellation evidence could not be encoded.", ex);
        }

        jdbc.update("""
                INSERT INTO sales_order_cancellations
                    (id, sales_order_id, sales_order_number_snapshot, reason, production_started,
                     affected_job_card_count, affected_wip_quantity, affected_finished_box_count,
                     affected_reservation_count, affected_dispatch_count, evidence_snapshot, cancelled_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?::jsonb, ?)
                """, cancellationId, salesOrderId, order.number(), cleanReason,
                productionHold.productionStarted(), productionHold.jobCards().size(), productionHold.totalAvailableWip(),
                warehouseHold.finishedBoxesHeld(), warehouseHold.reservationsHeld(), dispatchCount,
                evidenceJson, actorId);

        String cancellationReference = "SOC:" + cancellationId.toString().replace("-", "");
        jdbc.update("""
                UPDATE sales_dispatch_requests
                SET status = 'CANCELLED', cancellation_reference = ?,
                    cancellation_reason = ?, cancelled_at = CURRENT_TIMESTAMP,
                    cancelled_by = ?, updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                    version = version + 1
                WHERE sales_order_id = ? AND status <> 'CANCELLED'
                """, cancellationReference, cleanReason, actorId, actorId, salesOrderId);
        jdbc.update("""
                UPDATE sales_orders
                SET status = 'CANCELLED', updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                    version = version + 1
                WHERE id = ?
                """, actorId, salesOrderId);

        audit.record(actorId, "SALES_ORDER_CANCELLED_WITH_OPERATIONAL_HOLDS",
                "SALES_ORDER", salesOrderId, cleanReason,
                Map.of("status", order.status()),
                Map.of("status", "CANCELLED", "cancellationId", cancellationId.toString(),
                        "jobCardsHeld", productionHold.jobCards().size(),
                        "wipHeld", productionHold.totalAvailableWip().toPlainString(),
                        "finishedBoxesHeld", warehouseHold.finishedBoxesHeld(),
                        "reservationsHeld", warehouseHold.reservationsHeld(),
                        "dispatchShipmentsHeld", dispatchCount));
        return new CancellationView(cancellationId, salesOrderId, order.number(), "CANCELLED",
                productionHold.jobCards().size(), productionHold.totalAvailableWip(),
                warehouseHold.finishedBoxesHeld(), warehouseHold.reservationsHeld(), dispatchCount,
                productionDecisionRequired ? "PENDING_PRODUCTION_MANAGER_DECISION"
                        : "NO_PRODUCTION_JOB_CARD; DISPATCH_CANCELLED; WAREHOUSE_RESERVATIONS_RELEASED");
    }

    @Transactional
    public ProductionDecisionView decideProductionOutcome(UUID cancellationId, String decision,
            String decisionNote, UUID actorId) {
        String cleanNote = required(decisionNote, 500, "Production Manager decision note");
        if (!"STOP_AND_TRANSFER_TO_BUFFER".equals(decision)
                && !"CONTINUE_AS_BUFFER_STOCK".equals(decision)) {
            throw new IllegalArgumentException("Choose STOP_AND_TRANSFER_TO_BUFFER or CONTINUE_AS_BUFFER_STOCK.");
        }
        String orderNumber = jdbc.query("""
                SELECT sales_order_number_snapshot
                FROM sales_order_cancellations
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> rs.getString(1), cancellationId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order cancellation record not found."));
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_order_cancellation_production_decisions
                WHERE cancellation_id = ?
                """, Long.class, cancellationId) > 0) {
            throw new ConflictException("The Production Manager has already decided this cancellation.");
        }

        // Preserve the cancellation lock order: Dispatch, Production, Warehouse.
        dispatch.resolveCancellation(cancellationId, cleanNote, actorId);
        production.resolveCancellation(cancellationId, decision, cleanNote, actorId);
        warehouse.resolveCancellation(cancellationId, cleanNote, actorId);

        UUID decisionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_order_cancellation_production_decisions
                    (id, cancellation_id, decision, decision_note, decided_by)
                VALUES (?, ?, ?, ?, ?)
                """, decisionId, cancellationId, decision, cleanNote, actorId);
        audit.record(actorId, "PRODUCTION_MANAGER_SALES_CANCELLATION_DECIDED",
                "SALES_ORDER_CANCELLATION", cancellationId, cleanNote, null,
                Map.of("salesOrderNumber", orderNumber, "decision", decision,
                        "decisionId", decisionId.toString()));
        return new ProductionDecisionView(decisionId, cancellationId, orderNumber, decision,
                cleanNote, actorId, "BUFFER_STOCK_DESIGNATED; FINISHED_GOODS_AVAILABLE_SUBJECT_TO_QUALITY; RAW_MATERIAL_RECONCILIATION_REQUIRED");
    }

    private static String required(String value, int max, String label) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required.");
        String clean = value.trim();
        if (clean.length() > max) throw new IllegalArgumentException(label + " cannot exceed " + max + " characters.");
        return clean;
    }

    private record OrderRow(String number, String status) {}
    public record CancellationView(UUID cancellationId, UUID salesOrderId, String salesOrderNumber,
            String orderStatus, int jobCardsHeld, BigDecimal availableWipHeld,
            int finishedBoxesHeld, int reservationsHeld, int dispatchShipmentsHeld,
            String dispositionStatus) {}
    public record ProductionDecisionView(UUID decisionId, UUID cancellationId, String salesOrderNumber,
            String decision, String decisionNote, UUID decidedBy, String stockDisposition) {}
}
