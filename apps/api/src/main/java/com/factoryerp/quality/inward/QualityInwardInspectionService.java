package com.factoryerp.quality.inward;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.quality.QualityInwardDispositionPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

@Service
public class QualityInwardInspectionService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final QualityInwardDispositionPort warehouse;

    public QualityInwardInspectionService(JdbcTemplate jdbc, AuditService audit,
                                          QualityInwardDispositionPort warehouse) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.warehouse = warehouse;
    }

    @Transactional
    public QualityInwardInspectionView record(QualityInwardInspectionSubmission submission,
                                              UUID inspectorAccountId) {
        boolean alreadyInspected = Boolean.TRUE.equals(jdbc.queryForObject("""
                SELECT EXISTS (
                    SELECT 1 FROM quality_inward_inspections
                    WHERE warehouse_inward_id = ?
                )
                """, Boolean.class, submission.warehouseInwardId()));
        if (alreadyInspected) {
            throw new ConflictException("A Quality inspection has already been recorded for this Warehouse inward.");
        }
        var inward = warehouse.findPendingInward(submission.warehouseInwardId())
                .orElseThrow(() -> new NotFoundException("Pending Warehouse inward was not found."));
        BigDecimal accepted = submission.acceptedQuantity();
        if (accepted.compareTo(inward.checkedQuantity()) > 0) {
            throw new IllegalArgumentException("Accepted quantity cannot exceed the checked quantity.");
        }
        if (submission.disposition() == QualityInwardDisposition.ACCEPT && accepted.signum() <= 0) {
            throw new IllegalArgumentException("An accepted disposition requires a positive accepted quantity.");
        }
        if (submission.disposition() != QualityInwardDisposition.ACCEPT && accepted.signum() != 0) {
            throw new IllegalArgumentException("Hold and Reject dispositions must have zero accepted quantity.");
        }

        UUID decisionId = UUID.randomUUID();
        Instant inspectedAt = Instant.now();
        try {
            jdbc.update("""
                    INSERT INTO quality_inward_inspections
                        (id, warehouse_inward_id, goods_receipt_line_id, inspector_account_id,
                         inspected_at, disposition, accepted_quantity, checked_quantity,
                         checked_unit_id, inspection_notes)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    decisionId, inward.inwardId(), inward.goodsReceiptLineId(), inspectorAccountId,
                    Timestamp.from(inspectedAt), submission.disposition().name(), accepted,
                    inward.checkedQuantity(), inward.checkedUnitId(), submission.inspectionNotes().trim());
        } catch (org.springframework.dao.DuplicateKeyException exception) {
            throw new ConflictException("A Quality inspection has already been recorded for this Warehouse inward.");
        }

        // Same database transaction: if Warehouse cannot safely apply the decision,
        // the Quality inspection insert is rolled back as well.
        warehouse.applyDisposition(inward.inwardId(), decisionId,
                submission.disposition().name(), accepted, inspectorAccountId);

        audit.record(inspectorAccountId, "QUALITY_INWARD_INSPECTION_RECORDED",
                "QUALITY_INWARD_INSPECTION", decisionId, submission.inspectionNotes().trim(), null,
                Map.of("warehouseInwardId", inward.inwardId().toString(),
                        "goodsReceiptLineId", inward.goodsReceiptLineId().toString(),
                        "disposition", submission.disposition().name(),
                        "acceptedQuantity", accepted.toPlainString()));

        return get(decisionId);
    }

    @Transactional(readOnly = true)
    public QualityInwardInspectionView get(UUID inspectionId) {
        return jdbc.query("""
                SELECT q.id, q.warehouse_inward_id, q.goods_receipt_line_id,
                       wi.item_id, i.item_code, i.name AS item_name,
                       q.checked_quantity, q.checked_unit_id, u.code AS checked_unit_code,
                       q.disposition, q.accepted_quantity, q.inspection_notes,
                       q.inspector_account_id, q.inspected_at
                FROM quality_inward_inspections q
                JOIN warehouse_inwards wi ON wi.id = q.warehouse_inward_id
                JOIN items i ON i.id = wi.item_id
                JOIN units_of_measure u ON u.id = q.checked_unit_id
                WHERE q.id = ?
                """, rs -> {
            if (!rs.next()) throw new NotFoundException("Quality inward inspection was not found.");
            return new QualityInwardInspectionView(
                    rs.getObject("id", UUID.class),
                    rs.getObject("warehouse_inward_id", UUID.class),
                    rs.getObject("goods_receipt_line_id", UUID.class),
                    rs.getObject("item_id", UUID.class),
                    rs.getString("item_code"),
                    rs.getString("item_name"),
                    rs.getBigDecimal("checked_quantity"),
                    rs.getObject("checked_unit_id", UUID.class),
                    rs.getString("checked_unit_code"),
                    QualityInwardDisposition.valueOf(rs.getString("disposition")),
                    rs.getBigDecimal("accepted_quantity"),
                    rs.getString("inspection_notes"),
                    rs.getObject("inspector_account_id", UUID.class),
                    rs.getTimestamp("inspected_at").toInstant());
        }, inspectionId);
    }
}
