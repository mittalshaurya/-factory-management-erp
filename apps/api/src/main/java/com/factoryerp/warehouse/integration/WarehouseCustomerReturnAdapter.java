package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.sales.SalesCustomerReturnLookup;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnReceipt;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnSnapshot;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

@Component
public class WarehouseCustomerReturnAdapter implements WarehouseCustomerReturnPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final SalesCustomerReturnLookup salesReturns;

    public WarehouseCustomerReturnAdapter(JdbcTemplate jdbc, AuditService audit,
            SalesCustomerReturnLookup salesReturns) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.salesReturns = salesReturns;
    }

    @Override
    @Transactional
    public List<CustomerReturnReceipt> receive(UUID returnId, UUID shipmentId,
            List<String> boxCodes, UUID actorId) {
        if (returnId == null || shipmentId == null || actorId == null
                || boxCodes == null || boxCodes.isEmpty()) {
            throw new IllegalArgumentException("Sales return, Dispatch shipment, at least one box QR and receiving actor are required.");
        }
        List<String> codes = boxCodes.stream().map(code -> code == null ? "" : code.trim()).toList();
        if (codes.stream().anyMatch(String::isBlank) || new HashSet<>(codes).size() != codes.size()) {
            throw new IllegalArgumentException("Returned box QR codes must be nonblank and unique.");
        }
        SalesCustomerReturnLookup.SalesCustomerReturnSnapshot header = salesReturns.findReturn(returnId)
                .orElseThrow(() -> new NotFoundException("Sales customer return was not found."));
        if (!shipmentId.equals(header.dispatchShipmentId())) {
            throw new ConflictException("Returned boxes must belong to the Dispatch shipment recorded on the Sales return.");
        }
        if (header.requestedQuantity().stripTrailingZeros().scale() > 0) {
            throw new ConflictException("Warehouse QR receipt requires a whole-box return quantity.");
        }
        // Serialize box-count validation for this return so concurrent receiving sessions
        // cannot each consume the same remaining quantity.
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))",
                rs -> { rs.next(); return null; }, returnId.toString());
        long newBoxCount = 0;
        for (String code : codes) {
            newBoxCount += jdbc.queryForObject("""
                    SELECT COUNT(*)
                    FROM warehouse_finished_boxes b
                    JOIN warehouse_stock_movements issue
                      ON issue.idempotency_key = 'dispatch-box-issue:' || b.id::text
                     AND issue.source_system = 'DISPATCH'
                     AND issue.source_record_id = ?
                    WHERE b.box_code = ?
                      AND NOT EXISTS (
                          SELECT 1 FROM warehouse_customer_return_receipts r
                          WHERE r.original_finished_box_id = b.id
                      )
                    """, Long.class, shipmentId, code);
        }
        long existingCount = jdbc.queryForObject("""
                SELECT COUNT(*) FROM warehouse_customer_return_receipts
                WHERE sales_customer_return_id = ?
                """, Long.class, returnId);
        if (existingCount + newBoxCount > header.requestedQuantity().longValueExact()) {
            throw new ConflictException("Received QR box count cannot exceed the quantity reported by Sales.");
        }

        List<CustomerReturnReceipt> result = new ArrayList<>();
        for (String code : codes) {
            List<BoxRow> boxes = jdbc.query("""
                    SELECT b.id, b.box_code, ba.item_id, ba.location_id
                    FROM warehouse_finished_boxes b
                    JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                    JOIN warehouse_stock_movements issue
                      ON issue.idempotency_key = 'dispatch-box-issue:' || b.id::text
                     AND issue.source_system = 'DISPATCH'
                     AND issue.source_record_id = ?
                    WHERE b.box_code = ?
                    FOR UPDATE OF b
                    """, (rs, row) -> new BoxRow(rs.getObject("id", UUID.class),
                    rs.getString("box_code"), rs.getObject("item_id", UUID.class),
                    rs.getObject("location_id", UUID.class)), shipmentId, code);
            if (boxes.isEmpty()) {
                throw new ConflictException("QR " + code + " is not a box issued by the linked Dispatch shipment.");
            }
            BoxRow box = boxes.getFirst();
            List<CustomerReturnReceipt> prior = jdbc.query("""
                    SELECT id, sales_customer_return_id, dispatch_shipment_id,
                           original_finished_box_id, original_box_code, item_id,
                           location_id, receipt_status, stock_movement_id, returned_finished_box_id,
                           (SELECT box_code FROM warehouse_finished_boxes WHERE id = returned_finished_box_id) AS returned_box_code
                    FROM warehouse_customer_return_receipts
                    WHERE original_finished_box_id = ?
                    FOR UPDATE
                    """, (rs, row) -> new CustomerReturnReceipt(
                    rs.getObject("id", UUID.class), rs.getObject("sales_customer_return_id", UUID.class),
                    rs.getObject("dispatch_shipment_id", UUID.class),
                    rs.getObject("original_finished_box_id", UUID.class), rs.getString("original_box_code"),
                    rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class),
                    rs.getString("receipt_status"), rs.getObject("stock_movement_id", UUID.class),
                    rs.getObject("returned_finished_box_id", UUID.class), rs.getString("returned_box_code")), box.id());
            if (!prior.isEmpty()) {
                CustomerReturnReceipt receipt = prior.getFirst();
                if (!returnId.equals(receipt.salesCustomerReturnId())) {
                    throw new ConflictException("This physical box is already linked to another customer return.");
                }
                result.add(receipt);
                continue;
            }
            UUID receiptId = UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO warehouse_customer_return_receipts
                        (id, sales_customer_return_id, dispatch_shipment_id,
                         original_finished_box_id, original_box_code, item_id, location_id, received_by)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """, receiptId, returnId, shipmentId, box.id(), box.code(),
                    box.itemId(), box.locationId(), actorId);
            result.add(new CustomerReturnReceipt(receiptId, returnId, shipmentId, box.id(),
                    box.code(), box.itemId(), box.locationId(), "PENDING_QUALITY", null, null, null));
        }
        audit.record(actorId, "WAREHOUSE_CUSTOMER_RETURN_RECEIVED", "SALES_CUSTOMER_RETURN",
                returnId, null, Map.of("dispatchShipmentId", shipmentId.toString()),
                Map.of("receivedBoxCodes", result.stream().map(CustomerReturnReceipt::originalBoxCode).toList()));
        return result;
    }

    @Override
    @Transactional
    public Optional<CustomerReturnSnapshot> findReceipt(UUID receiptId) {
        if (receiptId == null) return Optional.empty();
        return jdbc.query("""
                SELECT r.id, r.sales_customer_return_id, r.dispatch_shipment_id,
                       r.original_finished_box_id, r.original_box_code, r.item_id,
                       i.item_code, i.name AS item_name, r.location_id, l.code AS location_code,
                       r.receipt_status
                FROM warehouse_customer_return_receipts r
                JOIN items i ON i.id = r.item_id
                JOIN storage_locations l ON l.id = r.location_id
                WHERE r.id = ?
                FOR UPDATE OF r
                """, this::snapshot, receiptId).stream().findFirst();
    }


    @Override
    @Transactional(readOnly = true)
    public List<CustomerReturnReceipt> listForReturn(UUID returnId) {
        return jdbc.query("""
                SELECT id, sales_customer_return_id, dispatch_shipment_id,
                       original_finished_box_id, original_box_code, item_id,
                       location_id, receipt_status, stock_movement_id, returned_finished_box_id,
                       (SELECT box_code FROM warehouse_finished_boxes WHERE id = returned_finished_box_id) AS returned_box_code
                FROM warehouse_customer_return_receipts
                WHERE sales_customer_return_id = ?
                ORDER BY received_at, original_box_code
                """, (rs, row) -> new CustomerReturnReceipt(
                rs.getObject("id", UUID.class), rs.getObject("sales_customer_return_id", UUID.class),
                rs.getObject("dispatch_shipment_id", UUID.class),
                rs.getObject("original_finished_box_id", UUID.class), rs.getString("original_box_code"),
                rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class),
                rs.getString("receipt_status"), rs.getObject("stock_movement_id", UUID.class),
                rs.getObject("returned_finished_box_id", UUID.class), rs.getString("returned_box_code")), returnId);
    }


    @Override
    @Transactional(readOnly = true)
    public WarehouseCustomerReturnPort.ReturnReceiptSummary getSummary(UUID returnId) {
        return jdbc.query("""
                SELECT COUNT(*) AS received_count,
                       COUNT(*) FILTER (WHERE receipt_status IN ('PENDING_QUALITY','HELD')) AS pending_count,
                       COUNT(*) FILTER (WHERE receipt_status = 'QUALITY_APPROVED') AS approved_count,
                       COUNT(*) FILTER (WHERE receipt_status = 'REJECTED') AS rejected_count
                FROM warehouse_customer_return_receipts
                WHERE sales_customer_return_id = ?
                """, (rs, row) -> new WarehouseCustomerReturnPort.ReturnReceiptSummary(
                rs.getLong("received_count"), rs.getLong("pending_count"),
                rs.getLong("approved_count"), rs.getLong("rejected_count")), returnId)
                .getFirst();
    }

    @Override
    @Transactional(readOnly = true)
    public List<CustomerReturnSnapshot> listPendingQuality() {
        return jdbc.query("""
                SELECT r.id, r.sales_customer_return_id, r.dispatch_shipment_id,
                       r.original_finished_box_id, r.original_box_code, r.item_id,
                       i.item_code, i.name AS item_name, r.location_id, l.code AS location_code,
                       r.receipt_status
                FROM warehouse_customer_return_receipts r
                JOIN items i ON i.id = r.item_id
                JOIN storage_locations l ON l.id = r.location_id
                WHERE r.receipt_status IN ('PENDING_QUALITY','HELD')
                ORDER BY r.received_at, r.original_box_code
                """, this::snapshot);
    }

    @Override
    @Transactional
    public void recordQualityDisposition(UUID receiptId, UUID decisionId,
            CustomerReturnQualityDisposition disposition, UUID inspectorId) {
        if (receiptId == null || decisionId == null || disposition == null || inspectorId == null) {
            throw new IllegalArgumentException("Return receipt, Quality decision and inspector are required.");
        }
        ReturnRow receipt = jdbc.query("""
                SELECT id, sales_customer_return_id, original_finished_box_id, original_box_code, item_id, location_id,
                       receipt_status, quality_decision_reference, stock_movement_id
                FROM warehouse_customer_return_receipts
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new ReturnRow(rs.getObject("id", UUID.class),
                rs.getObject("sales_customer_return_id", UUID.class), rs.getObject("original_finished_box_id", UUID.class), rs.getString("original_box_code"),
                rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class),
                rs.getString("receipt_status"), rs.getObject("quality_decision_reference", UUID.class),
                rs.getObject("stock_movement_id", UUID.class)), receiptId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Warehouse customer-return receipt was not found."));
        String target = switch (disposition) {
            case APPROVED -> "QUALITY_APPROVED";
            case HELD -> "HELD";
            case REJECTED -> "REJECTED";
        };
        if (target.equals(receipt.status()) && decisionId.equals(receipt.decisionId())) return;
        if (!List.of("PENDING_QUALITY", "HELD").contains(receipt.status())) {
            throw new ConflictException("A final customer-return Quality disposition cannot be overwritten.");
        }
        UUID movementId = null;
        UUID returnedBoxId = null;
        String returnedBoxCodeForAudit = null;
        if (disposition == CustomerReturnQualityDisposition.APPROVED) {
            movementId = UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO warehouse_stock_movements
                        (id, item_id, movement_type, quantity, destination_location_id,
                         source_system, source_record_id, idempotency_key, reason, actor_account_id)
                    VALUES (?, ?, 'RETURN_IN', 1, ?, 'CUSTOMER_RETURN', ?, ?, ?, ?)
                    """, movementId, receipt.itemId(), receipt.locationId(), receipt.id(),
                    "customer-return:" + receipt.id() + ":quality-accept",
                    "Customer return cleared by Quality decision " + decisionId, inspectorId);
            BoxOrigin origin = jdbc.query("""
                    SELECT ba.production_job_card_reference
                    FROM warehouse_finished_boxes b
                    JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                    WHERE b.id = ?
                    """, (rs, row) -> new BoxOrigin(rs.getString("production_job_card_reference")),
                    receipt.originalBoxId()).stream().findFirst()
                    .orElseThrow(() -> new NotFoundException("Original production batch for the returned box was not found."));
            UUID returnedBatchId = UUID.randomUUID();
            UUID newBoxId = UUID.randomUUID();
            String returnedBatchReference = "RET-BATCH-" + returnedBatchId;
            String returnedBoxCode = "RET-" + newBoxId;
            returnedBoxCodeForAudit = returnedBoxCode;
            jdbc.update("""
                    INSERT INTO warehouse_finished_box_batches
                        (id, batch_reference, production_job_card_reference, item_id, location_id,
                         box_count, status, created_by_account_id)
                    VALUES (?, ?, ?, ?, ?, 1, 'CLEARED', ?)
                    """, returnedBatchId, returnedBatchReference, origin.productionJobCardReference(),
                    receipt.itemId(), receipt.locationId(), inspectorId);
            jdbc.update("""
                    INSERT INTO warehouse_finished_boxes
                        (id, batch_id, box_code, status, quality_decision_reference,
                         quality_decided_by_account_id, quality_decided_at, stock_movement_id,
                         customer_return_receipt_id)
                    VALUES (?, ?, ?, 'AVAILABLE', ?, ?, CURRENT_TIMESTAMP, ?, ?)
                    """, newBoxId, returnedBatchId, returnedBoxCode, decisionId,
                    inspectorId, movementId, receipt.id());
            returnedBoxId = newBoxId;
        }
        jdbc.update("""
                UPDATE warehouse_customer_return_receipts
                SET receipt_status = ?, quality_decision_reference = ?, quality_decided_by = ?,
                    quality_decided_at = CURRENT_TIMESTAMP, stock_movement_id = ?,
                    returned_finished_box_id = ?
                WHERE id = ?
                """, target, decisionId, inspectorId, movementId, returnedBoxId, receiptId);
        audit.record(inspectorId, "WAREHOUSE_CUSTOMER_RETURN_QUALITY_DISPOSITION_RECORDED",
                "WAREHOUSE_CUSTOMER_RETURN_RECEIPT", receiptId, null,
                Map.of("receiptStatus", receipt.status()),
                Map.of("receiptStatus", target, "qualityDecisionReference", decisionId.toString(),
                        "stockMovementId", movementId == null ? "" : movementId.toString(),
                        "returnedFinishedBoxId", returnedBoxId == null ? "" : returnedBoxId.toString(),
                        "returnedBoxCode", returnedBoxCodeForAudit == null ? "" : returnedBoxCodeForAudit));
    }

    private CustomerReturnSnapshot snapshot(java.sql.ResultSet rs, int row) throws java.sql.SQLException {
        return new CustomerReturnSnapshot(rs.getObject("id", UUID.class),
                rs.getObject("sales_customer_return_id", UUID.class),
                rs.getObject("dispatch_shipment_id", UUID.class),
                rs.getObject("original_finished_box_id", UUID.class), rs.getString("original_box_code"),
                rs.getObject("item_id", UUID.class), rs.getString("item_code"), rs.getString("item_name"),
                rs.getObject("location_id", UUID.class), rs.getString("location_code"),
                rs.getString("receipt_status"));
    }

    private record BoxOrigin(String productionJobCardReference) {}
    private record BoxRow(UUID id, String code, UUID itemId, UUID locationId) {}
    private record ReturnRow(UUID id, UUID returnId, UUID originalBoxId, String boxCode, UUID itemId, UUID locationId,
            String status, UUID decisionId, UUID movementId) {}
}
