package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.dispatch.DispatchWarehouseAllocationRecorder;
import com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.warehouse.domain.WarehouseStockMovement;
import com.factoryerp.warehouse.repository.WarehouseStockMovementRepository;
import com.factoryerp.warehouse.repository.WarehouseStockReservationRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/**
 * Warehouse-owned, box-level Dispatch allocation. Each reserved QR box is
 * represented by one existing stock-reservation row; factory exit posts one
 * immutable ISSUE movement per scanned box. No new stock schema is required.
 */
@Service
public class WarehouseDispatchAllocationAdapter implements WarehouseDispatchAllocationPort {
    private final JdbcTemplate jdbc;
    private final ItemRepository items;
    private final StorageLocationRepository locations;
    private final WarehouseStockMovementRepository movements;
    private final WarehouseStockReservationRepository reservations;
    private final DispatchWarehouseAllocationRecorder dispatch;
    private final UserAccountRepository accounts;
    private final AuditService audit;

    public WarehouseDispatchAllocationAdapter(JdbcTemplate jdbc, ItemRepository items,
            StorageLocationRepository locations, WarehouseStockMovementRepository movements,
            WarehouseStockReservationRepository reservations, DispatchWarehouseAllocationRecorder dispatch,
            UserAccountRepository accounts, AuditService audit) {
        this.jdbc = jdbc;
        this.items = items;
        this.locations = locations;
        this.movements = movements;
        this.reservations = reservations;
        this.dispatch = dispatch;
        this.accounts = accounts;
        this.audit = audit;
    }

    @Override
    @Transactional
    public AllocationSnapshot allocate(UUID dispatchId, UUID batchId, UUID itemId, UUID locationId, UUID actorId) {
        var shipment = dispatch.findShipmentForUpdate(dispatchId)
                .orElseThrow(() -> new NotFoundException("Dispatch shipment was not found."));
        if (!"ASSIGNED".equals(shipment.status())) throw new ConflictException("Finished boxes can be allocated only to an ASSIGNED shipment.");
        String previousAllocationReference = shipment.warehouseAllocationReference();
        if (previousAllocationReference != null) {
            AllocationSnapshot existing = getAllocation(dispatchId, previousAllocationReference);
            if ("ACTIVE".equals(existing.status())) {
                if (!batchId.equals(existing.batchId()) || !itemId.equals(existing.itemId()) || !locationId.equals(existing.locationId())
                        || shipment.plannedShipmentQuantity().compareTo(existing.allocatedQuantity()) != 0) {
                    throw new ConflictException("A different Warehouse allocation already exists for this shipment. Release it through the approved quantity-change workflow first.");
                }
                return existing;
            }
            if (!"RELEASED".equals(existing.status())) {
                throw new ConflictException("A consumed or otherwise resolved Warehouse allocation cannot be replaced.");
            }
            if (!batchId.equals(existing.batchId()) || !itemId.equals(existing.itemId())
                    || !locationId.equals(existing.locationId())) {
                throw new ConflictException("A replacement allocation must retain the original batch, item and location.");
            }
        }

        BigDecimal quantity = shipment.plannedShipmentQuantity();
        if (quantity == null || quantity.signum() <= 0 || quantity.stripTrailingZeros().scale() > 0) {
            throw new ConflictException("Dispatch allocation quantity must be a positive whole number of finished boxes.");
        }
        int boxCount;
        try { boxCount = quantity.intValueExact(); }
        catch (ArithmeticException ex) { throw new ConflictException("Dispatch allocation quantity is outside the supported box count."); }

        Item item = items.findByIdForUpdate(itemId).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active finished-box item was not found."));
        if (item.getItemType() != ItemType.FINISHED_GOOD) {
            throw new ConflictException("Only items classified as Finished Good can be allocated to Dispatch.");
        }
        if (!"BOX".equals(item.getBaseUnit().getCode())) {
            throw new ConflictException("Finished-box Dispatch allocation requires base unit BOX.");
        }
        StorageLocation location = locations.findById(locationId).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active finished-box storage location was not found."));
        BigDecimal onHand = movements.calculateLocationOnHand(itemId, locationId);
        BigDecimal reserved = reservations.calculateReserved(itemId, locationId, null);
        BigDecimal available = (onHand == null ? BigDecimal.ZERO : onHand)
                .subtract(reserved == null ? BigDecimal.ZERO : reserved);
        if (available.compareTo(quantity) < 0) {
            throw new ConflictException("Warehouse available finished-box stock is below the planned Dispatch quantity.");
        }

        String allocationReference = "DSP:" + UUID.randomUUID().toString().replace("-", "");
        List<BoxCandidate> boxes = jdbc.query("""
                SELECT b.id, b.box_code
                FROM warehouse_finished_boxes b
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                WHERE ba.id = ? AND ba.item_id = ? AND ba.location_id = ? AND b.status = 'AVAILABLE' AND b.cancellation_hold_id IS NULL
                  AND b.stock_movement_id IS NOT NULL
                  AND NOT EXISTS (
                      SELECT 1 FROM warehouse_stock_reservations r
                      WHERE r.status = 'ACTIVE'
                        AND r.idempotency_key LIKE 'dispatch-box-reservation:' || b.id::text || ':%'
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM warehouse_stock_movements m
                      WHERE m.idempotency_key = 'dispatch-box-issue:' || b.id::text
                  )
                ORDER BY b.created_at ASC, b.id ASC
                LIMIT ?
                FOR UPDATE OF b SKIP LOCKED
                """, (rs, row) -> new BoxCandidate(
                rs.getObject("id", UUID.class), rs.getString("box_code")), batchId, itemId, locationId, boxCount);
        if (boxes.size() != boxCount) {
            throw new ConflictException("Not enough unallocated, Quality-approved QR boxes are available at this location.");
        }

        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        for (BoxCandidate box : boxes) {
            jdbc.update("""
                    INSERT INTO warehouse_stock_reservations
                        (id, item_id, location_id, reel_id, quantity, source_system,
                         source_record_id, idempotency_key, status, actor_account_id)
                    VALUES (?, ?, ?, NULL, 1, ?, ?, ?, 'ACTIVE', ?)
                    """, UUID.randomUUID(), itemId, locationId, allocationReference, dispatchId,
                    reservationKey(box.id(), allocationReference), actorId);
        }

        if (previousAllocationReference == null) {
            dispatch.recordWarehouseAllocation(dispatchId, allocationReference, quantity, actorId);
        } else {
            dispatch.recordWarehouseReallocation(dispatchId, previousAllocationReference, allocationReference, quantity, actorId);
        }
        audit.record(actorId, "WAREHOUSE_FINISHED_BOXES_ALLOCATED_TO_DISPATCH",
                "DISPATCH_SHIPMENT", dispatchId, null, null,
                Map.of("allocationReference", allocationReference, "itemId", itemId.toString(),
                        "locationId", locationId.toString(), "batchId", batchId.toString(),
                        "dispatchProductReference", shipment.productReference() == null ? "" : shipment.productReference(),
                        "allocatedQuantity", quantity.toPlainString(),
                        "boxCodes", boxes.stream().map(BoxCandidate::boxCode).toList()));
        return new AllocationSnapshot(allocationReference, dispatchId, batchId, itemId, locationId, quantity, "ACTIVE");
    }


    @Override
    @Transactional(readOnly = true)
    public List<EligibleDispatchShipment> listEligibleDispatchShipments() {
        return dispatch.listAllocatableShipments().stream().map(shipment ->
                new EligibleDispatchShipment(shipment.id(), shipment.dispatchReference(),
                        shipment.salesOrderReference(), shipment.customerReference(), shipment.productReference(),
                        shipment.plannedShipmentQuantity(), shipment.status())).toList();
    }

    @Override
    @Transactional(readOnly = true)
    public AllocationSnapshot getCurrentAllocation(UUID dispatchId) {
        var shipment = dispatch.findShipment(dispatchId)
                .orElseThrow(() -> new NotFoundException("Dispatch shipment was not found."));
        if (shipment.warehouseAllocationReference() == null) {
            throw new NotFoundException("No Warehouse allocation is recorded for this Dispatch shipment.");
        }
        return getAllocation(dispatchId, shipment.warehouseAllocationReference());
    }

    @Override
    @Transactional(readOnly = true)
    public List<AllocatedBox> listCurrentAllocatedBoxes(UUID dispatchId) {
        var shipment = dispatch.findShipment(dispatchId)
                .orElseThrow(() -> new NotFoundException("Dispatch shipment was not found."));
        if (shipment.warehouseAllocationReference() == null) return List.of();
        return listAllocatedBoxes(dispatchId, shipment.warehouseAllocationReference());
    }

    @Override
    @Transactional(readOnly = true)
    public AllocationSnapshot getAllocation(UUID dispatchId, String allocationReference) {
        List<ReservationRow> rows = reservationRows(dispatchId, allocationReference, false);
        if (rows.isEmpty()) throw new NotFoundException("Warehouse Dispatch allocation was not found.");
        ReservationRow first = rows.getFirst();
        BigDecimal quantity = rows.stream().map(ReservationRow::quantity).reduce(BigDecimal.ZERO, BigDecimal::add);
        String status = rows.stream().map(ReservationRow::status).distinct().count() == 1 ? first.status() : "MIXED";
        return new AllocationSnapshot(allocationReference, dispatchId, first.batchId(), first.itemId(), first.locationId(), quantity, status);
    }

    @Override
    @Transactional(readOnly = true)
    public List<AllocatedBox> listAllocatedBoxes(UUID dispatchId, String allocationReference) {
        return reservationRows(dispatchId, allocationReference, false).stream()
                .map(row -> new AllocatedBox(row.boxId(), row.boxCode(), row.itemId(), row.locationId(), row.status()))
                .toList();
    }

    @Override
    @Transactional
    public AllocatedBox validateAllocatedBox(UUID dispatchId, String allocationReference, String boxCode) {
        String code = boxCode == null ? "" : boxCode.trim();
        if (code.isEmpty()) throw new IllegalArgumentException("Box QR code is required.");
        List<ReservationRow> rows = jdbc.query("""
                SELECT b.id AS box_id, b.box_code, ba.id AS batch_id, r.item_id, r.location_id, r.quantity,
                       CASE WHEN b.cancellation_hold_id IS NOT NULL OR r.cancellation_hold_id IS NOT NULL
                            THEN 'HELD' ELSE r.status END AS status
                FROM warehouse_stock_reservations r
                JOIN warehouse_finished_boxes b
                  ON r.idempotency_key = 'dispatch-box-reservation:' || b.id::text || ':' || r.source_system
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                WHERE r.source_system = ? AND r.source_record_id = ?
                  AND r.status = 'ACTIVE' AND r.cancellation_hold_id IS NULL
                  AND b.status = 'AVAILABLE' AND b.cancellation_hold_id IS NULL AND b.box_code = ?
                FOR UPDATE OF r, b
                """, this::reservationRow, allocationReference, dispatchId, code);
        if (rows.isEmpty()) throw new ConflictException("This QR box is not part of the active Warehouse allocation for this shipment.");
        ReservationRow row = rows.getFirst();
        return new AllocatedBox(row.boxId(), row.boxCode(), row.itemId(), row.locationId(), row.status());
    }

    @Override
    @Transactional
    public ReleaseSnapshot releaseAllocation(UUID dispatchId, String allocationReference, UUID actorId) {
        if (allocationReference == null || allocationReference.isBlank()) {
            String reference = "WH-REL-NONE-" + dispatchId.toString().replace("-", "").substring(0, 16);
            audit.record(actorId, "WAREHOUSE_DISPATCH_ALLOCATION_RELEASE_NOOP", "DISPATCH_SHIPMENT",
                    dispatchId, "No allocation existed", null, Map.of("releaseReference", reference));
            return new ReleaseSnapshot(reference, 0);
        }
        List<ReservationRow> rows = reservationRows(dispatchId, allocationReference, true);
        if (rows.isEmpty()) throw new NotFoundException("Warehouse Dispatch allocation was not found.");
        if (rows.stream().anyMatch(row -> "CONSUMED".equals(row.status()))) {
            throw new ConflictException("A consumed Dispatch allocation cannot be released.");
        }
        int released = (int) rows.stream().filter(row -> "ACTIVE".equals(row.status())).count();
        if (released > 0) {
            jdbc.update("""
                    UPDATE warehouse_stock_reservations
                    SET status = 'RELEASED', resolved_at = ?
                    WHERE source_system = ? AND source_record_id = ? AND status = 'ACTIVE'
                    """, Timestamp.from(Instant.now()), allocationReference, dispatchId);
        }
        String releaseReference = "WH-REL-" + allocationReference;
        audit.record(actorId, "WAREHOUSE_DISPATCH_ALLOCATION_RELEASED", "DISPATCH_SHIPMENT",
                dispatchId, null, Map.of("allocationReference", allocationReference),
                Map.of("releaseReference", releaseReference, "releasedBoxCount", released));
        return new ReleaseSnapshot(releaseReference, released);
    }

    @Override
    @Transactional
    public ConsumptionSnapshot consumeAllocation(UUID dispatchId, String allocationReference,
            List<String> scannedBoxCodes, UUID actorId) {
        List<ReservationRow> rows = reservationRows(dispatchId, allocationReference, true);
        if (rows.isEmpty()) throw new NotFoundException("Warehouse Dispatch allocation was not found.");
        List<String> codes = scannedBoxCodes == null ? List.of() : scannedBoxCodes.stream().map(String::trim).toList();
        if (new HashSet<>(codes).size() != codes.size()) throw new ConflictException("A QR box can be scanned only once for a shipment.");
        Set<String> reservedCodes = rows.stream().map(ReservationRow::boxCode).collect(java.util.stream.Collectors.toSet());
        if (!reservedCodes.equals(new HashSet<>(codes))) {
            throw new ConflictException("The scanned QR boxes must exactly match the Warehouse allocation before factory exit.");
        }
        if (rows.stream().anyMatch(row -> !"ACTIVE".equals(row.status()))) {
            if (rows.stream().allMatch(row -> "CONSUMED".equals(row.status()))) {
                List<UUID> priorMovements = codes.stream().map(code -> rows.stream()
                        .filter(row -> row.boxCode().equals(code)).findFirst().orElseThrow())
                        .map(row -> {
                            WarehouseStockMovement movement = movements.findByIdempotencyKey(issueKey(row.boxId()))
                                    .orElseThrow(() -> new ConflictException("Consumed allocation is missing its stock issue movement."));
                            if (!dispatchId.equals(movement.getSourceRecordId())) {
                                throw new ConflictException("A finished box was issued by a different Dispatch shipment.");
                            }
                            return movement.getId();
                        })
                        .toList();
                return new ConsumptionSnapshot("WH-ISSUE-" + allocationReference, priorMovements.size(), priorMovements);
            }
            throw new ConflictException("Warehouse Dispatch allocation is not fully active.");
        }

        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        List<UUID> movementIds = new ArrayList<>();
        for (String code : codes) {
            ReservationRow row = rows.stream().filter(value -> value.boxCode().equals(code)).findFirst().orElseThrow();
            var prior = movements.findByIdempotencyKey(issueKey(row.boxId()));
            if (prior.isPresent()) {
                if (!dispatchId.equals(prior.get().getSourceRecordId())) {
                    throw new ConflictException("This finished box was already issued by another Dispatch shipment.");
                }
                movementIds.add(prior.get().getId());
                continue;
            }
            Item item = items.findByIdForUpdate(row.itemId()).filter(Item::isActive).orElseThrow(() -> new NotFoundException("Active finished-box item was not found."));
            StorageLocation location = locations.findById(row.locationId()).filter(StorageLocation::isActive).orElseThrow(() -> new NotFoundException("Active finished-box location was not found."));
            WarehouseStockMovement movement = movements.save(new WarehouseStockMovement(item, null, "ISSUE",
                    BigDecimal.ONE, location, null, "DISPATCH", dispatchId, issueKey(row.boxId()),
                    null, null, "Finished box dispatched on " + dispatchId, actor));
            movementIds.add(movement.getId());
        }
        jdbc.update("""
                UPDATE warehouse_stock_reservations
                SET status = 'CONSUMED', resolved_at = ?
                WHERE source_system = ? AND source_record_id = ? AND status = 'ACTIVE'
                """, Timestamp.from(Instant.now()), allocationReference, dispatchId);
        audit.record(actorId, "WAREHOUSE_FINISHED_BOXES_ISSUED_TO_DISPATCH", "DISPATCH_SHIPMENT",
                dispatchId, null, Map.of("allocationReference", allocationReference),
                Map.of("issuedBoxCount", movementIds.size(), "movementIds", movementIds.stream().map(UUID::toString).toList()));
        return new ConsumptionSnapshot("WH-ISSUE-" + allocationReference, movementIds.size(), movementIds);
    }

    private List<ReservationRow> reservationRows(UUID dispatchId, String allocationReference, boolean lock) {
        String sql = """
                SELECT b.id AS box_id, b.box_code, ba.id AS batch_id, r.item_id, r.location_id, r.quantity,
                       CASE WHEN b.cancellation_hold_id IS NOT NULL OR r.cancellation_hold_id IS NOT NULL
                            THEN 'HELD' ELSE r.status END AS status
                FROM warehouse_stock_reservations r
                JOIN warehouse_finished_boxes b
                  ON r.idempotency_key = 'dispatch-box-reservation:' || b.id::text || ':' || r.source_system
                JOIN warehouse_finished_box_batches ba ON ba.id = b.batch_id
                WHERE r.source_system = ? AND r.source_record_id = ?
                ORDER BY b.created_at ASC, b.id ASC
                """ + (lock ? " FOR UPDATE OF r, b" : "");
        return jdbc.query(sql, this::reservationRow, allocationReference, dispatchId);
    }

    private ReservationRow reservationRow(ResultSet rs, int row) throws SQLException {
        return new ReservationRow(rs.getObject("box_id", UUID.class), rs.getString("box_code"),
                rs.getObject("batch_id", UUID.class), rs.getObject("item_id", UUID.class), rs.getObject("location_id", UUID.class),
                rs.getBigDecimal("quantity"), rs.getString("status"));
    }

    private static String reservationKey(UUID boxId, String allocationReference) {
        return "dispatch-box-reservation:" + boxId + ":" + allocationReference;
    }

    private static String issueKey(UUID boxId) {
        return "dispatch-box-issue:" + boxId;
    }

    private record BoxCandidate(UUID id, String boxCode) {}
    private record ReservationRow(UUID boxId, String boxCode, UUID batchId, UUID itemId, UUID locationId,
                                  BigDecimal quantity, String status) {}
}
