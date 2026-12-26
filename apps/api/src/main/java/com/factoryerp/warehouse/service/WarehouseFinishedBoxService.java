package com.factoryerp.warehouse.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.production.ProductionFinishedBoxOutputLookup;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class WarehouseFinishedBoxService {
    private static final int MAX_BOXES_PER_BATCH = 5000;

    private final JdbcTemplate jdbc;
    private final ItemRepository items;
    private final StorageLocationRepository locations;
    private final UserAccountRepository accounts;
    private final AuditService audit;
    private final ProductionFinishedBoxOutputLookup productionOutputs;

    public WarehouseFinishedBoxService(JdbcTemplate jdbc, ItemRepository items,
                                       StorageLocationRepository locations,
                                       UserAccountRepository accounts, AuditService audit,
                                       ProductionFinishedBoxOutputLookup productionOutputs) {
        this.jdbc = jdbc;
        this.items = items;
        this.locations = locations;
        this.accounts = accounts;
        this.audit = audit;
        this.productionOutputs = productionOutputs;
    }

    @Transactional
    public FinishedBoxBatchView receiveBatch(ReceiveBatchRequest request, UUID actorId) {
        String batchReference = requireText(request.batchReference(), "Batch reference", 80);
        String jobCardReference = requireText(request.productionJobCardReference(),
                "Production Job Card reference", 120);
        if (request.boxCount() == null || request.boxCount() < 1 || request.boxCount() > MAX_BOXES_PER_BATCH) {
            throw new IllegalArgumentException("Box count must be between 1 and " + MAX_BOXES_PER_BATCH + ".");
        }
        var productionOutput = productionOutputs.findByJobCardNumberForUpdate(jobCardReference)
                .orElseThrow(() -> new NotFoundException("Production Job Card was not found."));
        if ("CANCELLED".equals(productionOutput.status())) {
            throw new ConflictException("Finished boxes cannot be received against a cancelled Production Job Card.");
        }
        if ("COMPLETED".equals(productionOutput.status())) {
            throw new ConflictException("Finished boxes cannot be added after final Production Job Card completion.");
        }
        if (productionOutput.bundledBoxCount() < 1) {
            throw new ConflictException("Production has not recorded any finished bundles for this Job Card.");
        }
        Long previouslyRegistered = jdbc.queryForObject("""
                SELECT COALESCE(SUM(batch.box_count), 0)
                FROM warehouse_finished_box_batches batch
                WHERE batch.production_job_card_reference = ?
                  AND NOT EXISTS (
                      SELECT 1 FROM warehouse_finished_boxes returned_box
                      WHERE returned_box.batch_id = batch.id
                        AND returned_box.customer_return_receipt_id IS NOT NULL
                  )
                """, Long.class, productionOutput.jobCardNumber());
        long alreadyReceived = previouslyRegistered == null ? 0L : previouslyRegistered;
        if (alreadyReceived + request.boxCount() > productionOutput.bundledBoxCount()) {
            throw new ConflictException("Finished-box receipt would exceed the boxes recorded in Production bundles.");
        }
        jobCardReference = productionOutput.jobCardNumber();

        UUID mappedItemId = productionOutput.finishedGoodItemId();
        if (mappedItemId == null) {
            throw new ConflictException("The Job Card's Box Specification has no Finished Good inventory mapping. Update the specification mapping before receiving finished boxes.");
        }
        if (request.itemId() != null && !request.itemId().equals(mappedItemId)) {
            throw new ConflictException("Finished-box item must match the Finished Good item mapped to the Job Card's immutable Box Specification version.");
        }
        Item item = items.findById(mappedItemId).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active mapped Finished Good item was not found."));
        if (item.getItemType() != ItemType.FINISHED_GOOD) {
            throw new ConflictException("Only items classified as Finished Good can be received as finished boxes.");
        }
        if (!"BOX".equalsIgnoreCase(item.getBaseUnit().getCode())) {
            throw new ConflictException("A Finished Good must use BOX as its base unit.");
        }
        StorageLocation location = locations.findById(request.locationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active finished-box storage location was not found."));
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));

        UUID batchId = UUID.randomUUID();
        int inserted = jdbc.update("""
                INSERT INTO warehouse_finished_box_batches
                    (id, batch_reference, production_job_card_reference, item_id, location_id,
                     box_count, status, created_by_account_id)
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING_QUALITY', ?)
                ON CONFLICT (batch_reference) DO NOTHING
                """, batchId, batchReference, jobCardReference, item.getId(), location.getId(),
                request.boxCount(), actor.getId());
        if (inserted != 1) {
            throw new ConflictException("A finished-box batch with this reference already exists.");
        }

        List<FinishedBoxView> boxes = new ArrayList<>(request.boxCount());
        for (int i = 0; i < request.boxCount(); i++) {
            UUID boxId = UUID.randomUUID();
            String boxCode = "BOX-" + UUID.randomUUID().toString().replace("-", "").substring(0, 20).toUpperCase();
            jdbc.update("""
                    INSERT INTO warehouse_finished_boxes (id, batch_id, box_code, status)
                    VALUES (?, ?, ?, 'PENDING_QUALITY')
                    """, boxId, batchId, boxCode);
            boxes.add(new FinishedBoxView(boxId, boxCode, "PENDING_QUALITY", null, null));
        }

        audit.record(actorId, "WAREHOUSE_FINISHED_BOX_BATCH_RECEIVED",
                "WAREHOUSE_FINISHED_BOX_BATCH", batchId, null, null,
                Map.of("batchReference", batchReference, "productionJobCardReference", jobCardReference,
                        "itemId", item.getId().toString(), "locationId", location.getId().toString(),
                        "boxCount", request.boxCount(), "status", "PENDING_QUALITY"));
        return new FinishedBoxBatchView(batchId, batchReference, jobCardReference,
                item.getId(), item.getCode(), item.getName(), item.getBaseUnit().getCode(),
                location.getId(), location.getCode(), request.boxCount(), 0, 0,
                request.boxCount(), 0, "PENDING_QUALITY", boxes);
    }

    @Transactional(readOnly = true)
    public List<FinishedBoxBatchView> listBatches() {
        return jdbc.query("""
                SELECT ba.id, ba.batch_reference, ba.production_job_card_reference,
                       ba.item_id, i.item_code, i.name AS item_name, u.code AS base_unit_code,
                       ba.location_id, l.code AS location_code, ba.box_count,
                       CASE WHEN COUNT(b.id) FILTER (WHERE b.cancellation_hold_id IS NOT NULL) > 0
                            THEN 'CANCELLATION_HOLD' ELSE ba.status END AS status,
                       COUNT(b.id) FILTER (WHERE b.status = 'AVAILABLE' AND b.cancellation_hold_id IS NULL
                           AND NOT EXISTS (
                               SELECT 1 FROM warehouse_stock_reservations r
                               WHERE r.status = 'ACTIVE'
                                 AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%'
                           )
                           AND NOT EXISTS (
                               SELECT 1 FROM warehouse_stock_movements m
                               WHERE m.idempotency_key = 'dispatch-box-issue:' || b.id::text
                           )) AS available_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'REJECTED') AS rejected_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'PENDING_QUALITY') AS pending_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'HELD') AS held_count
                FROM warehouse_finished_box_batches ba
                JOIN items i ON i.id = ba.item_id
                JOIN units_of_measure u ON u.id = i.base_unit_id
                JOIN storage_locations l ON l.id = ba.location_id
                JOIN warehouse_finished_boxes b ON b.batch_id = ba.id
                GROUP BY ba.id, i.item_code, i.name, u.code, l.code
                ORDER BY ba.created_at DESC
                """, this::batchRow);
    }

    @Transactional(readOnly = true)
    public List<PendingQualityBoxView> listPendingQualityBoxes() {
        return jdbc.query("""
                SELECT b.id, b.box_code, b.status, ba.id AS batch_id, ba.batch_reference,
                       ba.production_job_card_reference, ba.item_id, i.item_code, i.name AS item_name,
                       u.code AS base_unit_code, ba.location_id, l.code AS location_code
                FROM warehouse_finished_boxes b
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                JOIN items i ON i.id = ba.item_id
                JOIN units_of_measure u ON u.id = i.base_unit_id
                JOIN storage_locations l ON l.id = ba.location_id
                WHERE b.status IN ('PENDING_QUALITY', 'HELD') AND b.cancellation_hold_id IS NULL
                ORDER BY ba.created_at ASC, b.box_code ASC
                """, (rs, row) -> new PendingQualityBoxView(
                rs.getObject("id", UUID.class), rs.getString("box_code"), rs.getString("status"),
                rs.getObject("batch_id", UUID.class), rs.getString("batch_reference"),
                rs.getString("production_job_card_reference"), rs.getObject("item_id", UUID.class),
                rs.getString("item_code"), rs.getString("item_name"), rs.getString("base_unit_code"),
                rs.getObject("location_id", UUID.class), rs.getString("location_code")));
    }

    @Transactional(readOnly = true)
    public FinishedBoxBatchView getBatch(UUID batchId) {
        List<FinishedBoxBatchView> batches = jdbc.query("""
                SELECT ba.id, ba.batch_reference, ba.production_job_card_reference,
                       ba.item_id, i.item_code, i.name AS item_name, u.code AS base_unit_code,
                       ba.location_id, l.code AS location_code, ba.box_count,
                       CASE WHEN COUNT(b.id) FILTER (WHERE b.cancellation_hold_id IS NOT NULL) > 0
                            THEN 'CANCELLATION_HOLD' ELSE ba.status END AS status,
                       COUNT(b.id) FILTER (WHERE b.status = 'AVAILABLE' AND b.cancellation_hold_id IS NULL
                           AND NOT EXISTS (
                               SELECT 1 FROM warehouse_stock_reservations r
                               WHERE r.status = 'ACTIVE'
                                 AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%'
                           )
                           AND NOT EXISTS (
                               SELECT 1 FROM warehouse_stock_movements m
                               WHERE m.idempotency_key = 'dispatch-box-issue:' || b.id::text
                           )) AS available_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'REJECTED') AS rejected_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'PENDING_QUALITY') AS pending_count,
                       COUNT(b.id) FILTER (WHERE b.status = 'HELD') AS held_count
                FROM warehouse_finished_box_batches ba
                JOIN items i ON i.id = ba.item_id
                JOIN units_of_measure u ON u.id = i.base_unit_id
                JOIN storage_locations l ON l.id = ba.location_id
                JOIN warehouse_finished_boxes b ON b.batch_id = ba.id
                WHERE ba.id = ?
                GROUP BY ba.id, i.item_code, i.name, u.code, l.code
                """, this::batchRow, batchId);
        if (batches.isEmpty()) throw new NotFoundException("Finished-box batch was not found.");
        FinishedBoxBatchView batch = batches.getFirst();
        List<FinishedBoxView> boxes = jdbc.query("""
                SELECT b.id, b.box_code,
                       CASE
                           WHEN b.cancellation_hold_id IS NOT NULL THEN 'CANCELLED_HOLD'
                           WHEN EXISTS (SELECT 1 FROM warehouse_stock_movements m
                                        WHERE m.idempotency_key = 'dispatch-box-issue:' || b.id::text)
                               THEN 'DISPATCHED'
                           WHEN EXISTS (SELECT 1 FROM warehouse_stock_reservations r
                                        WHERE r.status = 'ACTIVE'
                                          AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%')
                               THEN 'ALLOCATED'
                           ELSE b.status
                       END AS status,
                       b.quality_decision_reference, b.stock_movement_id
                FROM warehouse_finished_boxes b
                WHERE b.batch_id = ?
                ORDER BY b.box_code
                """, (rs, row) -> boxRow(rs), batchId);
        return withBoxes(batch, boxes);
    }

    @Transactional(readOnly = true)
    public FinishedBoxView scanBox(String boxCode) {
        String code = requireText(boxCode, "Box QR code", 80);
        List<FinishedBoxView> boxes = jdbc.query("""
                SELECT b.id, b.box_code,
                       CASE
                           WHEN b.cancellation_hold_id IS NOT NULL THEN 'CANCELLED_HOLD'
                           WHEN EXISTS (SELECT 1 FROM warehouse_stock_movements m
                                        WHERE m.idempotency_key = 'dispatch-box-issue:' || b.id::text)
                               THEN 'DISPATCHED'
                           WHEN EXISTS (SELECT 1 FROM warehouse_stock_reservations r
                                        WHERE r.status = 'ACTIVE'
                                          AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%')
                               THEN 'ALLOCATED'
                           ELSE b.status
                       END AS status,
                       b.quality_decision_reference, b.stock_movement_id
                FROM warehouse_finished_boxes b
                WHERE b.box_code = ?
                """, (rs, row) -> boxRow(rs), code);
        if (boxes.isEmpty()) throw new NotFoundException("Finished box QR code was not found.");
        return boxes.getFirst();
    }

    private FinishedBoxBatchView batchRow(ResultSet rs, int row) throws SQLException {
        return new FinishedBoxBatchView(
                rs.getObject("id", UUID.class), rs.getString("batch_reference"),
                rs.getString("production_job_card_reference"), rs.getObject("item_id", UUID.class),
                rs.getString("item_code"), rs.getString("item_name"), rs.getString("base_unit_code"),
                rs.getObject("location_id", UUID.class), rs.getString("location_code"),
                rs.getInt("box_count"), rs.getLong("available_count"), rs.getLong("rejected_count"),
                rs.getLong("pending_count"), rs.getLong("held_count"), rs.getString("status"), List.of());
    }

    private FinishedBoxView boxRow(ResultSet rs) throws SQLException {
        UUID decision = rs.getObject("quality_decision_reference", UUID.class);
        UUID movement = rs.getObject("stock_movement_id", UUID.class);
        return new FinishedBoxView(rs.getObject("id", UUID.class), rs.getString("box_code"),
                rs.getString("status"), decision, movement);
    }

    private FinishedBoxBatchView withBoxes(FinishedBoxBatchView batch, List<FinishedBoxView> boxes) {
        return new FinishedBoxBatchView(batch.id(), batch.batchReference(), batch.productionJobCardReference(),
                batch.itemId(), batch.itemCode(), batch.itemName(), batch.baseUnitCode(),
                batch.locationId(), batch.locationCode(), batch.boxCount(), batch.availableCount(),
                batch.rejectedCount(), batch.pendingQualityCount(), batch.heldCount(), batch.status(), boxes);
    }

    private static String requireText(String value, String label, int maxLength) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required.");
        String clean = value.strip();
        if (clean.length() > maxLength) throw new IllegalArgumentException(label + " cannot exceed " + maxLength + " characters.");
        return clean;
    }

    public record ReceiveBatchRequest(String batchReference, String productionJobCardReference,
                                      UUID itemId, UUID locationId, Integer boxCount) {}
    public record PendingQualityBoxView(UUID boxId, String boxCode, String status,
                                        UUID batchId, String batchReference,
                                        String productionJobCardReference, UUID itemId,
                                        String itemCode, String itemName, String baseUnitCode,
                                        UUID locationId, String locationCode) {}
    public record FinishedBoxBatchView(UUID id, String batchReference, String productionJobCardReference,
                                       UUID itemId, String itemCode, String itemName, String baseUnitCode,
                                       UUID locationId, String locationCode, int boxCount,
                                       long availableCount, long rejectedCount, long pendingQualityCount,
                                       long heldCount, String status, List<FinishedBoxView> boxes) {}
    public record FinishedBoxView(UUID id, String boxCode, String status,
                                   UUID qualityDecisionReference, UUID stockMovementId) {}
}
