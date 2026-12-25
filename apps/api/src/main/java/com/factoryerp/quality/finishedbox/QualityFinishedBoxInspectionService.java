package com.factoryerp.quality.finishedbox;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import com.factoryerp.integration.quality.WarehouseFinishedBoxQualityPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class QualityFinishedBoxInspectionService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final WarehouseFinishedBoxQualityPort warehouse;

    public QualityFinishedBoxInspectionService(JdbcTemplate jdbc, AuditService audit,
                                                WarehouseFinishedBoxQualityPort warehouse) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.warehouse = warehouse;
    }

    @Transactional
    public QualityFinishedBoxInspectionView record(QualityFinishedBoxInspectionSubmission submission,
                                                   UUID inspectorAccountId) {
        if (submission == null || submission.warehouseFinishedBoxId() == null
                || submission.disposition() == null || inspectorAccountId == null
                || submission.idempotencyKey() == null || submission.idempotencyKey().isBlank()) {
            throw new IllegalArgumentException("Finished box, disposition and inspector are required.");
        }
        String notes = submission.inspectionNotes() == null ? "" : submission.inspectionNotes().trim();
        if (notes.isEmpty() || notes.length() > 2000) {
            throw new IllegalArgumentException("Inspection findings are required and cannot exceed 2000 characters.");
        }

        String idempotencyKey = submission.idempotencyKey().trim();
        List<ExistingDecision> existing = jdbc.query("""
                SELECT id, warehouse_finished_box_id, disposition, inspection_notes
                FROM quality_finished_box_inspections
                WHERE idempotency_key = ?
                """, (rs, row) -> new ExistingDecision(
                rs.getObject("id", UUID.class),
                rs.getObject("warehouse_finished_box_id", UUID.class),
                rs.getString("disposition"), rs.getString("inspection_notes")), idempotencyKey);
        if (!existing.isEmpty()) {
            ExistingDecision decision = existing.getFirst();
            if (!decision.boxId().equals(submission.warehouseFinishedBoxId())
                    || !decision.disposition().equals(submission.disposition().name())
                    || !decision.notes().equals(notes)) {
                throw new com.factoryerp.common.ConflictException(
                        "This idempotency key was already used for a different Quality decision.");
            }
            return get(decision.id());
        }

        // Recheck after acquiring the box row lock. This closes the race where a
        // concurrent retry with the same key committed while this request waited.
        BoxSnapshot box = findBox(submission.warehouseFinishedBoxId());
        List<ExistingDecision> afterLock = jdbc.query("""
                SELECT id, warehouse_finished_box_id, disposition, inspection_notes
                FROM quality_finished_box_inspections
                WHERE idempotency_key = ?
                """, (rs, row) -> new ExistingDecision(
                rs.getObject("id", UUID.class),
                rs.getObject("warehouse_finished_box_id", UUID.class),
                rs.getString("disposition"), rs.getString("inspection_notes")), idempotencyKey);
        if (!afterLock.isEmpty()) {
            ExistingDecision decision = afterLock.getFirst();
            if (!decision.boxId().equals(box.boxId())
                    || !decision.disposition().equals(submission.disposition().name())
                    || !decision.notes().equals(notes)) {
                throw new com.factoryerp.common.ConflictException(
                        "This idempotency key was already used for a different Quality decision.");
            }
            return get(decision.id());
        }
        if (!List.of("PENDING_QUALITY", "HELD").contains(box.status())) {
            throw new com.factoryerp.common.ConflictException(
                    "Only a pending or held finished box can receive a Quality inspection.");
        }

        UUID decisionId = UUID.randomUUID();
        Instant inspectedAt = Instant.now();
        int inserted = jdbc.update("""
                INSERT INTO quality_finished_box_inspections
                    (id, idempotency_key, warehouse_finished_box_id, box_code, warehouse_batch_id, batch_reference,
                     production_job_card_reference, item_id, item_code, item_name,
                     warehouse_location_id, location_code, inspector_account_id,
                     inspected_at, disposition, inspection_notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT (idempotency_key) DO NOTHING
                """,
                decisionId, idempotencyKey, box.boxId(), box.boxCode(), box.batchId(), box.batchReference(),
                box.jobCardReference(), box.itemId(), box.itemCode(), box.itemName(),
                box.locationId(), box.locationCode(), inspectorAccountId,
                Timestamp.from(inspectedAt), submission.disposition().name(), notes);
        if (inserted != 1) {
            ExistingDecision decision = jdbc.queryForObject("""
                    SELECT id, warehouse_finished_box_id, disposition, inspection_notes
                    FROM quality_finished_box_inspections WHERE idempotency_key = ?
                    """, (rs, row) -> new ExistingDecision(
                    rs.getObject("id", UUID.class), rs.getObject("warehouse_finished_box_id", UUID.class),
                    rs.getString("disposition"), rs.getString("inspection_notes")), idempotencyKey);
            if (decision == null || !decision.boxId().equals(box.boxId())
                    || !decision.disposition().equals(submission.disposition().name())
                    || !decision.notes().equals(notes)) {
                throw new com.factoryerp.common.ConflictException(
                        "This idempotency key was already used for a different Quality decision.");
            }
            return get(decision.id());
        }

        // Quality records its own decision; Warehouse atomically applies the stock
        // state change and posts stock only for APPROVED. Both share this DB transaction.
        warehouse.recordDisposition(box.boxId(), decisionId, submission.disposition(), inspectorAccountId);

        audit.record(inspectorAccountId, "QUALITY_FINISHED_BOX_INSPECTION_RECORDED",
                "QUALITY_FINISHED_BOX_INSPECTION", decisionId, notes, null,
                Map.of("warehouseFinishedBoxId", box.boxId().toString(),
                        "boxCode", box.boxCode(), "batchReference", box.batchReference(),
                        "disposition", submission.disposition().name()));
        return get(decisionId);
    }

    @Transactional(readOnly = true)
    public QualityFinishedBoxInspectionView get(UUID inspectionId) {
        List<QualityFinishedBoxInspectionView> rows = jdbc.query("""
                SELECT id, warehouse_finished_box_id, box_code, warehouse_batch_id, batch_reference,
                       production_job_card_reference, item_id, item_code, item_name,
                       warehouse_location_id, location_code, disposition, inspection_notes,
                       inspector_account_id, inspected_at
                FROM quality_finished_box_inspections
                WHERE id = ?
                """, (rs, row) -> new QualityFinishedBoxInspectionView(
                rs.getObject("id", UUID.class),
                rs.getObject("warehouse_finished_box_id", UUID.class),
                rs.getString("box_code"),
                rs.getObject("warehouse_batch_id", UUID.class),
                rs.getString("batch_reference"),
                rs.getString("production_job_card_reference"),
                rs.getObject("item_id", UUID.class),
                rs.getString("item_code"),
                rs.getString("item_name"),
                rs.getObject("warehouse_location_id", UUID.class),
                rs.getString("location_code"),
                FinishedBoxQualityDisposition.valueOf(rs.getString("disposition")),
                rs.getString("inspection_notes"),
                rs.getObject("inspector_account_id", UUID.class),
                rs.getTimestamp("inspected_at").toInstant()), inspectionId);
        if (rows.isEmpty()) throw new NotFoundException("Finished-box Quality inspection was not found.");
        return rows.getFirst();
    }

    @Transactional(readOnly = true)
    public List<QualityFinishedBoxInspectionView> listForBox(UUID warehouseFinishedBoxId) {
        if (warehouseFinishedBoxId == null) throw new IllegalArgumentException("Warehouse finished box is required.");
        return jdbc.query("""
                SELECT id, warehouse_finished_box_id, box_code, warehouse_batch_id, batch_reference,
                       production_job_card_reference, item_id, item_code, item_name,
                       warehouse_location_id, location_code, disposition, inspection_notes,
                       inspector_account_id, inspected_at
                FROM quality_finished_box_inspections
                WHERE warehouse_finished_box_id = ?
                ORDER BY inspected_at DESC, id DESC
                """, (rs, row) -> new QualityFinishedBoxInspectionView(
                rs.getObject("id", UUID.class),
                rs.getObject("warehouse_finished_box_id", UUID.class),
                rs.getString("box_code"),
                rs.getObject("warehouse_batch_id", UUID.class),
                rs.getString("batch_reference"),
                rs.getString("production_job_card_reference"),
                rs.getObject("item_id", UUID.class),
                rs.getString("item_code"),
                rs.getString("item_name"),
                rs.getObject("warehouse_location_id", UUID.class),
                rs.getString("location_code"),
                FinishedBoxQualityDisposition.valueOf(rs.getString("disposition")),
                rs.getString("inspection_notes"),
                rs.getObject("inspector_account_id", UUID.class),
                rs.getTimestamp("inspected_at").toInstant()), warehouseFinishedBoxId);
    }

    private BoxSnapshot findBox(UUID boxId) {
        List<BoxSnapshot> rows = jdbc.query("""
                SELECT b.id, b.box_code, b.status, ba.id AS batch_id, ba.batch_reference,
                       ba.production_job_card_reference, ba.item_id, i.item_code, i.name AS item_name,
                       ba.location_id, l.code AS location_code
                FROM warehouse_finished_boxes b
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                JOIN items i ON i.id = ba.item_id
                JOIN storage_locations l ON l.id = ba.location_id
                WHERE b.id = ?
                FOR UPDATE OF b
                """, (rs, row) -> new BoxSnapshot(
                rs.getObject("id", UUID.class), rs.getString("box_code"), rs.getString("status"),
                rs.getObject("batch_id", UUID.class), rs.getString("batch_reference"),
                rs.getString("production_job_card_reference"), rs.getObject("item_id", UUID.class),
                rs.getString("item_code"), rs.getString("item_name"),
                rs.getObject("location_id", UUID.class), rs.getString("location_code")), boxId);
        if (rows.isEmpty()) throw new NotFoundException("Warehouse finished box was not found.");
        return rows.getFirst();
    }

    private record ExistingDecision(UUID id, UUID boxId, String disposition, String notes) {}

    private record BoxSnapshot(UUID boxId, String boxCode, String status,
                               UUID batchId, String batchReference, String jobCardReference,
                               UUID itemId, String itemCode, String itemName,
                               UUID locationId, String locationCode) {}
}
