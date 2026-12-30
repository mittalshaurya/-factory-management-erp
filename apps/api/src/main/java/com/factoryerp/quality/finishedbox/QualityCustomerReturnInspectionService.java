package com.factoryerp.quality.finishedbox;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnSnapshot;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class QualityCustomerReturnInspectionService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final WarehouseCustomerReturnPort warehouse;

    public QualityCustomerReturnInspectionService(JdbcTemplate jdbc, AuditService audit,
            WarehouseCustomerReturnPort warehouse) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.warehouse = warehouse;
    }

    @Transactional
    public QualityCustomerReturnInspectionView record(QualityCustomerReturnInspectionSubmission submission,
            UUID inspectorId) {
        if (submission == null || submission.warehouseCustomerReturnReceiptId() == null
                || submission.disposition() == null || inspectorId == null
                || submission.idempotencyKey() == null || submission.idempotencyKey().isBlank()) {
            throw new IllegalArgumentException("Return receipt, Quality disposition and inspector are required.");
        }
        String notes = submission.inspectionNotes() == null ? "" : submission.inspectionNotes().trim();
        if (notes.isEmpty() || notes.length() > 2000) {
            throw new IllegalArgumentException("Returned-box inspection findings are required and cannot exceed 2000 characters.");
        }
        String key = submission.idempotencyKey().trim();
        ExistingDecision prior = findByKey(key);
        if (prior != null) {
            verify(prior, submission, notes);
            return get(prior.id());
        }

        CustomerReturnSnapshot receipt = warehouse.findReceipt(submission.warehouseCustomerReturnReceiptId())
                .orElseThrow(() -> new NotFoundException("Warehouse customer-return receipt was not found."));
        ExistingDecision afterLock = findByKey(key);
        if (afterLock != null) {
            verify(afterLock, submission, notes);
            return get(afterLock.id());
        }
        if (!List.of("PENDING_QUALITY", "HELD").contains(receipt.receiptStatus())) {
            throw new ConflictException("Only a pending or held customer-return receipt can receive Quality inspection.");
        }

        UUID decisionId = UUID.randomUUID();
        Instant inspectedAt = Instant.now();
        int inserted = jdbc.update("""
                INSERT INTO quality_customer_return_inspections
                    (id, idempotency_key, warehouse_customer_return_receipt_id,
                     sales_customer_return_id, original_finished_box_id, original_box_code,
                     item_id, inspector_account_id, inspected_at, disposition, inspection_notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT (idempotency_key) DO NOTHING
                """, decisionId, key, receipt.id(), receipt.salesCustomerReturnId(),
                receipt.originalFinishedBoxId(), receipt.originalBoxCode(), receipt.itemId(),
                inspectorId, Timestamp.from(inspectedAt), submission.disposition().name(), notes);
        if (inserted != 1) {
            ExistingDecision raced = findByKey(key);
            if (raced == null) throw new ConflictException("The Quality decision could not be recorded; retry with the same idempotency key.");
            verify(raced, submission, notes);
            return get(raced.id());
        }

        warehouse.recordQualityDisposition(receipt.id(), decisionId, submission.disposition(), inspectorId);
        audit.record(inspectorId, "QUALITY_CUSTOMER_RETURN_INSPECTION_RECORDED",
                "QUALITY_CUSTOMER_RETURN_INSPECTION", decisionId, notes, null,
                Map.of("warehouseCustomerReturnReceiptId", receipt.id().toString(),
                        "originalBoxCode", receipt.originalBoxCode(),
                        "disposition", submission.disposition().name()));
        return get(decisionId);
    }

    @Transactional(readOnly = true)
    public List<CustomerReturnSnapshot> listPending() {
        return warehouse.listPendingQuality();
    }

    @Transactional(readOnly = true)
    public QualityCustomerReturnInspectionView get(UUID id) {
        return jdbc.query("""
                SELECT q.id, q.warehouse_customer_return_receipt_id, q.sales_customer_return_id,
                       q.original_finished_box_id, q.original_box_code, q.item_id,
                       i.item_code, i.name AS item_name, q.disposition,
                       q.inspection_notes, q.inspector_account_id, q.inspected_at
                FROM quality_customer_return_inspections q
                JOIN items i ON i.id = q.item_id
                WHERE q.id = ?
                """, (rs, row) -> new QualityCustomerReturnInspectionView(
                rs.getObject("id", UUID.class),
                rs.getObject("warehouse_customer_return_receipt_id", UUID.class),
                rs.getObject("sales_customer_return_id", UUID.class),
                rs.getObject("original_finished_box_id", UUID.class),
                rs.getString("original_box_code"), rs.getObject("item_id", UUID.class),
                rs.getString("item_code"), rs.getString("item_name"),
                CustomerReturnQualityDisposition.valueOf(rs.getString("disposition")),
                rs.getString("inspection_notes"), rs.getObject("inspector_account_id", UUID.class),
                rs.getTimestamp("inspected_at").toInstant()), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Customer-return Quality inspection was not found."));
    }

    private ExistingDecision findByKey(String key) {
        return jdbc.query("""
                SELECT id, warehouse_customer_return_receipt_id, disposition, inspection_notes
                FROM quality_customer_return_inspections
                WHERE idempotency_key = ?
                """, (rs, row) -> new ExistingDecision(rs.getObject("id", UUID.class),
                rs.getObject("warehouse_customer_return_receipt_id", UUID.class),
                rs.getString("disposition"), rs.getString("inspection_notes")), key)
                .stream().findFirst().orElse(null);
    }

    private void verify(ExistingDecision prior, QualityCustomerReturnInspectionSubmission submission, String notes) {
        if (!prior.receiptId().equals(submission.warehouseCustomerReturnReceiptId())
                || !prior.disposition().equals(submission.disposition().name())
                || !prior.notes().equals(notes)) {
            throw new ConflictException("This Quality idempotency key was already used for a different return inspection.");
        }
    }

    private record ExistingDecision(UUID id, UUID receiptId, String disposition, String notes) {}
}
