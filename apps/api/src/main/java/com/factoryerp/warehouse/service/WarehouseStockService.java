package com.factoryerp.warehouse.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

@Service
public class WarehouseStockService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public WarehouseStockService(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public List<StockBalanceView> stock(UUID itemId, UUID locationId) {
        String sql = """
                SELECT i.id AS item_id, l.id AS location_id,
                       COALESCE(SUM(CASE
                           WHEN sm.destination_location_id = l.id THEN sm.quantity_base
                           WHEN sm.source_location_id = l.id THEN -sm.quantity_base
                           ELSE 0 END), 0) AS on_hand,
                       COALESCE((SELECT SUM(r.quantity_base) FROM stock_reservations r
                           WHERE r.item_id = i.id AND r.location_id = l.id AND r.status = 'ACTIVE'), 0) AS reserved
                FROM items i
                JOIN storage_locations l ON l.active = TRUE
                LEFT JOIN stock_movements sm ON sm.item_id = i.id
                    AND (sm.destination_location_id = l.id OR sm.source_location_id = l.id)
                WHERE i.active = TRUE AND i.id = ? AND (CAST(? AS uuid) IS NULL OR l.id = ?)
                GROUP BY i.id, l.id
                HAVING COALESCE(SUM(CASE
                           WHEN sm.destination_location_id = l.id THEN sm.quantity_base
                           WHEN sm.source_location_id = l.id THEN -sm.quantity_base
                           ELSE 0 END), 0) <> 0
                    OR COALESCE((SELECT SUM(r.quantity_base) FROM stock_reservations r
                           WHERE r.item_id = i.id AND r.location_id = l.id AND r.status = 'ACTIVE'), 0) <> 0
                ORDER BY l.id
                """;
        return jdbc.query(sql, (rs, row) -> {
            BigDecimal onHand = rs.getBigDecimal("on_hand");
            BigDecimal reserved = rs.getBigDecimal("reserved");
            return new StockBalanceView(rs.getObject("item_id", UUID.class),
                    rs.getObject("location_id", UUID.class), onHand, reserved, onHand.subtract(reserved));
        }, itemId, locationId, locationId);
    }

    @Transactional(readOnly = true)
    public List<MovementView> movements(UUID itemId, LocalDate from, LocalDate to) {
        return jdbc.query("""
                SELECT id, item_id, reel_id, movement_type, quantity_base,
                       source_location_id, destination_location_id, source_system,
                       source_reference_id, idempotency_key, reason, actor_account_id, occurred_at
                FROM stock_movements
                WHERE (CAST(? AS uuid) IS NULL OR item_id = ?)
                  AND (CAST(? AS date) IS NULL OR occurred_at::date >= ?)
                  AND (CAST(? AS date) IS NULL OR occurred_at::date <= ?)
                ORDER BY occurred_at DESC, id DESC LIMIT 500
                """, (rs, row) -> new MovementView(
                rs.getObject("id", UUID.class), rs.getObject("item_id", UUID.class),
                rs.getObject("reel_id", UUID.class), rs.getString("movement_type"),
                rs.getBigDecimal("quantity_base"), rs.getObject("source_location_id", UUID.class),
                rs.getObject("destination_location_id", UUID.class), rs.getString("source_system"),
                rs.getObject("source_reference_id", UUID.class), rs.getString("idempotency_key"),
                rs.getString("reason"), rs.getObject("actor_account_id", UUID.class),
                rs.getTimestamp("occurred_at").toInstant()),
                itemId, itemId, from, from, to, to);
    }

    @Transactional
    public MovementView issue(IssueRequest request, UUID actorId) {
        lockItem(request.itemId());
        MovementView replay = findMovementByKey(request.idempotencyKey());
        if (replay != null) {
            if (!matchesMovement(replay, request.itemId(), request.reelId(), "ISSUE",
                    request.quantityBase(), request.sourceLocationId(), null, request.sourceType(), request.sourceId())) {
                throw new ConflictException("Idempotency key was already used for a different stock issue.");
            }
            return replay;
        }
        requireLocation(request.sourceLocationId());
        requireReelForItem(request.reelId(), request.itemId());
        requirePositive(request.quantityBase());
        BigDecimal available = available(request.itemId(), request.sourceLocationId(), request.reelId());
        if (available.compareTo(request.quantityBase()) < 0) {
            throw new ConflictException("Issue exceeds available stock at the selected location.");
        }
        MovementView movement = insertMovement(request.itemId(), request.reelId(), "ISSUE",
                request.quantityBase(), request.sourceLocationId(), null, request.sourceType(),
                request.sourceId(), request.idempotencyKey(), request.reason(), actorId, null);
        audit.record(actorId, "WAREHOUSE_STOCK_ISSUED", "STOCK_MOVEMENT", movement.id(),
                request.reason(), null, movementSnapshot(movement));
        return movement;
    }

    @Transactional
    public MovementView transfer(TransferRequest request, UUID actorId) {
        lockItem(request.itemId());
        MovementView replay = findMovementByKey(request.idempotencyKey());
        if (replay != null) {
            String sourceType = request.sourceId() == null ? null : "WAREHOUSE_TRANSFER";
            if (!matchesMovement(replay, request.itemId(), request.reelId(), "TRANSFER",
                    request.quantityBase(), request.sourceLocationId(), request.destinationLocationId(),
                    sourceType, request.sourceId())) {
                throw new ConflictException("Idempotency key was already used for a different stock transfer.");
            }
            return replay;
        }
        if (request.sourceLocationId().equals(request.destinationLocationId())) {
            throw new ConflictException("Source and destination locations must be different.");
        }
        requireLocation(request.sourceLocationId());
        requireLocation(request.destinationLocationId());
        requireReelForItem(request.reelId(), request.itemId());
        requirePositive(request.quantityBase());
        if (available(request.itemId(), request.sourceLocationId(), request.reelId())
                .compareTo(request.quantityBase()) < 0) {
            throw new ConflictException("Transfer exceeds unreserved stock at the source location.");
        }
        MovementView movement = insertMovement(request.itemId(), request.reelId(), "TRANSFER",
                request.quantityBase(), request.sourceLocationId(), request.destinationLocationId(),
                request.sourceId() == null ? null : "WAREHOUSE_TRANSFER", request.sourceId(), request.idempotencyKey(),
                request.reason(), actorId, null);
        audit.record(actorId, "WAREHOUSE_STOCK_TRANSFERRED", "STOCK_MOVEMENT", movement.id(),
                request.reason(), null, movementSnapshot(movement));
        return movement;
    }

    @Transactional
    public ReservationView reserve(ReservationRequest request, UUID actorId) {
        lockItem(request.itemId());
        ReservationView replay = findReservationByKey(request.idempotencyKey());
        if (replay != null) {
            if (!replay.itemId().equals(request.itemId())
                    || !Objects.equals(replay.reelId(), request.reelId())
                    || !replay.locationId().equals(request.locationId())
                    || !replay.sourceType().equals(request.sourceType())
                    || !replay.sourceId().equals(request.sourceId())
                    || replay.quantityBase().compareTo(request.quantityBase()) != 0) {
                throw new ConflictException("Idempotency key was already used for a different reservation.");
            }
            return replay;
        }
        requireLocation(request.locationId());
        requireReelForItem(request.reelId(), request.itemId());
        requirePositive(request.quantityBase());
        if (available(request.itemId(), request.locationId(), request.reelId())
                .compareTo(request.quantityBase()) < 0) {
            throw new ConflictException("Reservation exceeds available stock.");
        }
        UUID id = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO stock_reservations
                    (id,item_id,reel_id,location_id,source_type,source_id,quantity_base,
                     status,idempotency_key,reason,created_by)
                VALUES (?,?,?,?,?,?,?,'ACTIVE',?,?,?)
                """, id, request.itemId(), request.reelId(), request.locationId(),
                request.sourceType(), request.sourceId(), request.quantityBase(),
                request.idempotencyKey(), request.reason(), actorId);
        ReservationView view = reservation(id);
        audit.record(actorId, "WAREHOUSE_STOCK_RESERVED", "STOCK_RESERVATION", id,
                request.reason(), null, reservationSnapshot(view));
        return view;
    }

    @Transactional
    public ReservationView closeReservation(UUID id, boolean consume, String reason, UUID actorId) {
        ReservationView current = reservation(id);
        if (!"ACTIVE".equals(current.status())) throw new ConflictException("Reservation is already closed.");
        lockItem(current.itemId());
        int changed = jdbc.update("""
                UPDATE stock_reservations SET status = ?, closed_by = ?, closed_at = CURRENT_TIMESTAMP
                WHERE id = ? AND status = 'ACTIVE'
                """, consume ? "CONSUMED" : "RELEASED", actorId, id);
        if (changed != 1) throw new ConflictException("Reservation was closed by another request.");
        if (consume) {
            MovementView consumed = insertMovement(current.itemId(), current.reelId(), "ISSUE",
                    current.quantityBase(), current.locationId(), null, "RESERVATION", id,
                    "reservation-consume:" + id, reason == null ? "Reserved stock consumed" : reason,
                    actorId, null);
            audit.record(actorId, "WAREHOUSE_STOCK_ISSUED", "STOCK_MOVEMENT", consumed.id(),
                    reason, null, movementSnapshot(consumed));
        }
        ReservationView updated = reservation(id);
        audit.record(actorId, consume ? "WAREHOUSE_RESERVATION_CONSUMED" : "WAREHOUSE_RESERVATION_RELEASED",
                "STOCK_RESERVATION", id, reason, reservationSnapshot(current), reservationSnapshot(updated));
        return updated;
    }

    @Transactional
    public MovementView adjust(AdjustmentRequest request, UUID actorId) {
        lockItem(request.itemId());
        MovementView replay = findMovementByKey(request.idempotencyKey());
        if (replay != null) {
            UUID source = request.deltaBase().signum() < 0 ? request.locationId() : null;
            UUID destination = request.deltaBase().signum() > 0 ? request.locationId() : null;
            String sourceType = request.sourceId() == null ? null : "WAREHOUSE_ADJUSTMENT";
            if (!matchesMovement(replay, request.itemId(), request.reelId(), "ADJUSTMENT",
                    request.deltaBase().abs(), source, destination, sourceType, request.sourceId())) {
                throw new ConflictException("Idempotency key was already used for a different stock adjustment.");
            }
            return replay;
        }
        requireLocation(request.locationId());
        if (request.deltaBase().compareTo(BigDecimal.ZERO) == 0) {
            throw new ConflictException("Adjustment must change stock by a non-zero quantity.");
        }
        UUID source = request.deltaBase().signum() < 0 ? request.locationId() : null;
        UUID destination = request.deltaBase().signum() > 0 ? request.locationId() : null;
        BigDecimal quantity = request.deltaBase().abs();
        if (source != null && available(request.itemId(), source, request.reelId()).compareTo(quantity) < 0) {
            throw new ConflictException("Negative adjustment would reduce stock below reserved quantity.");
        }
        MovementView movement = insertMovement(request.itemId(), request.reelId(), "ADJUSTMENT",
                quantity, source, destination, request.sourceId() == null ? null : "WAREHOUSE_ADJUSTMENT", request.sourceId(),
                request.idempotencyKey(), request.reason(), actorId, null);
        audit.record(actorId, "WAREHOUSE_STOCK_ADJUSTED", "STOCK_MOVEMENT", movement.id(),
                request.reason(), null, movementSnapshot(movement));
        return movement;
    }

    @Transactional(readOnly = true)
    public List<ReservationView> reservations(UUID itemId) {
        return jdbc.query("""
                SELECT id FROM stock_reservations
                WHERE (CAST(? AS uuid) IS NULL OR item_id = ?)
                ORDER BY created_at DESC LIMIT 500
                """, (rs, row) -> reservation(rs.getObject(1, UUID.class)), itemId, itemId);
    }

    @Transactional(readOnly = true)
    public List<StocktakeView> listStocktakes(String status) {
        List<UUID> ids = jdbc.query("""
                SELECT id FROM stocktakes
                WHERE (CAST(? AS varchar) IS NULL OR status = ?)
                ORDER BY created_at DESC LIMIT 200
                """, (rs, row) -> rs.getObject(1, UUID.class), status, status);
        return ids.stream().map(this::stocktake).toList();
    }

    @Transactional(readOnly = true)
    public StocktakeView getStocktake(UUID id) {
        return stocktake(id);
    }

    @Transactional
    public StocktakeView createStocktake(StocktakeRequest request, UUID actorId) {
        if (request.lines() == null || request.lines().isEmpty()) {
            throw new ConflictException("A stocktake must contain at least one counted line.");
        }
        UUID id = UUID.randomUUID();
        jdbc.update("INSERT INTO stocktakes (id, stocktake_date, counted_by) VALUES (?,?,?)",
                id, request.stocktakeDate(), actorId);
        Set<String> scopes = new HashSet<>();
        for (StocktakeLineRequest line : request.lines()) {
            lockItem(line.itemId());
            requireLocation(line.locationId());
            requireReelForItem(line.reelId(), line.itemId());
            requireNonNegative(line.physicalQuantityBase());
            String scope = line.itemId() + "|" + line.locationId() + "|" + line.reelId();
            if (!scopes.add(scope)) throw new ConflictException("Duplicate item/location/reel in stocktake.");
            BigDecimal book = onHand(line.itemId(), line.locationId(), line.reelId());
            BigDecimal variance = line.physicalQuantityBase().subtract(book);
            jdbc.update("""
                    INSERT INTO stocktake_lines
                        (id,stocktake_id,item_id,location_id,reel_id,book_quantity_base,
                         physical_quantity_base,variance_base,counted_at)
                    VALUES (?,?,?,?,?,?,?,?,CURRENT_TIMESTAMP)
                    """, UUID.randomUUID(), id, line.itemId(), line.locationId(), line.reelId(),
                    book, line.physicalQuantityBase(), variance);
        }
        StocktakeView view = stocktake(id);
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_CREATED", "STOCKTAKE", id,
                "Physical stocktake recorded", null, stocktakeSnapshot(view));
        return view;
    }

    @Transactional
    public StocktakeView submitStocktake(UUID id, UUID actorId) {
        StocktakeView current = stocktake(id);
        if (!"DRAFT".equals(current.status())) throw new ConflictException("Only a draft stocktake can be submitted.");
        int changed = jdbc.update("""
                UPDATE stocktakes SET status = 'SUBMITTED', submitted_at = CURRENT_TIMESTAMP
                WHERE id = ? AND status = 'DRAFT'
                """, id);
        if (changed != 1) throw new ConflictException("Stocktake status changed concurrently.");
        StocktakeView updated = stocktake(id);
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_SUBMITTED", "STOCKTAKE", id,
                "Stocktake submitted for review", stocktakeSnapshot(current), stocktakeSnapshot(updated));
        return updated;
    }

    @Transactional
    public StocktakeView reviewStocktake(UUID id, boolean approve, String reviewNote, UUID actorId) {
        StocktakeView current = stocktake(id);
        if (!"SUBMITTED".equals(current.status())) {
            throw new ConflictException("Only a submitted stocktake can be reviewed.");
        }
        List<StocktakeLineView> lines = stocktakeLines(id);
        if (lines.isEmpty() || lines.stream().anyMatch(line -> line.physicalQuantityBase() == null)) {
            throw new ConflictException("Every stocktake line must have a physical count before approval.");
        }
        if (approve) {
            for (StocktakeLineView line : lines) {
                BigDecimal delta = line.varianceBase();
                if (delta.compareTo(BigDecimal.ZERO) == 0) continue;
                lockItem(line.itemId());
                if (delta.signum() < 0
                        && available(line.itemId(), line.locationId(), line.reelId()).compareTo(delta.abs()) < 0) {
                    throw new ConflictException("Stocktake decrease would reduce stock below active reservations.");
                }
                UUID source = delta.signum() < 0 ? line.locationId() : null;
                UUID destination = delta.signum() > 0 ? line.locationId() : null;
                insertMovement(line.itemId(), line.reelId(), "ADJUSTMENT", delta.abs(),
                        source, destination, "STOCKTAKE", line.id(),
                        "stocktake:" + id + ":line:" + line.id(),
                        "Approved stocktake variance", actorId, null);
            }
        }
        int changed = jdbc.update("""
                UPDATE stocktakes SET status = ?, approved_by = ?, approved_at = CURRENT_TIMESTAMP,
                    review_note = ? WHERE id = ? AND status = 'SUBMITTED'
                """, approve ? "APPROVED" : "REJECTED", actorId, reviewNote, id);
        if (changed != 1) throw new ConflictException("Stocktake status changed concurrently.");
        StocktakeView updated = stocktake(id);
        audit.record(actorId, approve ? "WAREHOUSE_STOCKTAKE_APPROVED" : "WAREHOUSE_STOCKTAKE_REJECTED",
                "STOCKTAKE", id, reviewNote, stocktakeSnapshot(current), stocktakeSnapshot(updated));
        return updated;
    }

    @Transactional
    public MovementView reverseMovement(UUID id, String reason, String idempotencyKey, UUID actorId) {
        MovementView original = movement(id);
        lockItem(original.itemId());
        MovementView replay = findMovementByKey(idempotencyKey);
        if (replay != null) {
            if (!"REVERSAL".equals(replay.movementType())
                    || !"REVERSAL".equals(replay.sourceType())
                    || !id.equals(replay.sourceId())) {
                throw new ConflictException("Idempotency key was already used for a different movement.");
            }
            return replay;
        }
        if (Boolean.TRUE.equals(jdbc.queryForObject(
                "SELECT EXISTS(SELECT 1 FROM stock_movements WHERE reversal_of_id = ?)",
                Boolean.class, id))) {
            throw new ConflictException("This movement has already been reversed.");
        }
        UUID source = original.destinationLocationId();
        UUID destination = original.sourceLocationId();
        if (source != null && available(original.itemId(), source, original.reelId())
                .compareTo(original.quantityBase()) < 0) {
            throw new ConflictException("Reversal would reduce stock below the available quantity.");
        }
        MovementView reversal = insertMovement(original.itemId(), original.reelId(), "REVERSAL",
                original.quantityBase(), source, destination, "REVERSAL", id,
                idempotencyKey, reason, actorId, id);
        audit.record(actorId, "WAREHOUSE_MOVEMENT_REVERSED", "STOCK_MOVEMENT", reversal.id(),
                reason, movementSnapshot(original), movementSnapshot(reversal));
        return reversal;
    }

    private BigDecimal onHand(UUID itemId, UUID locationId, UUID reelId) {
        return jdbc.queryForObject("""
                SELECT COALESCE(SUM(
                    CASE WHEN destination_location_id = ? THEN quantity_base ELSE 0 END
                    - CASE WHEN source_location_id = ? THEN quantity_base ELSE 0 END), 0)
                FROM stock_movements
                WHERE item_id = ? AND (CAST(? AS uuid) IS NULL OR reel_id = ?)
                  AND (source_location_id = ? OR destination_location_id = ?)
                """, BigDecimal.class, locationId, locationId, itemId, reelId, reelId, locationId, locationId);
    }

    private void requireNonNegative(BigDecimal quantity) {
        if (quantity == null || quantity.compareTo(BigDecimal.ZERO) < 0) {
            throw new ConflictException("Physical quantity cannot be negative.");
        }
    }

    private StocktakeView stocktake(UUID id) {
        List<StocktakeHeader> headers = jdbc.query("""
                SELECT id,stocktake_date,status,counted_by,submitted_at,approved_by,approved_at,review_note,created_at
                FROM stocktakes WHERE id = ?
                """, (rs, row) -> new StocktakeHeader(rs.getObject("id", UUID.class),
                rs.getDate("stocktake_date").toLocalDate(), rs.getString("status"),
                rs.getObject("counted_by", UUID.class),
                rs.getTimestamp("submitted_at") == null ? null : rs.getTimestamp("submitted_at").toInstant(),
                rs.getObject("approved_by", UUID.class),
                rs.getTimestamp("approved_at") == null ? null : rs.getTimestamp("approved_at").toInstant(),
                rs.getString("review_note"), rs.getTimestamp("created_at").toInstant()), id);
        if (headers.isEmpty()) throw new NotFoundException("Stocktake not found.");
        StocktakeHeader header = headers.getFirst();
        return new StocktakeView(header.id(), header.stocktakeDate(), header.status(), header.countedBy(),
                header.submittedAt(), header.approvedBy(), header.approvedAt(), header.reviewNote(),
                header.createdAt(), stocktakeLines(id));
    }

    private List<StocktakeLineView> stocktakeLines(UUID id) {
        return jdbc.query("""
                SELECT id,stocktake_id,item_id,location_id,reel_id,book_quantity_base,
                       physical_quantity_base,variance_base,counted_at
                FROM stocktake_lines WHERE stocktake_id = ? ORDER BY id
                """, (rs, row) -> new StocktakeLineView(rs.getObject("id", UUID.class),
                rs.getObject("stocktake_id", UUID.class), rs.getObject("item_id", UUID.class),
                rs.getObject("location_id", UUID.class), rs.getObject("reel_id", UUID.class),
                rs.getBigDecimal("book_quantity_base"), rs.getBigDecimal("physical_quantity_base"),
                rs.getBigDecimal("variance_base"),
                rs.getTimestamp("counted_at") == null ? null : rs.getTimestamp("counted_at").toInstant()), id);
    }

    private Map<String, Object> stocktakeSnapshot(StocktakeView view) {
        return Map.of("date", view.stocktakeDate().toString(), "status", view.status(),
                "lineCount", view.lines().size());
    }

    private MovementView insertMovement(UUID itemId, UUID reelId, String type, BigDecimal quantity,
                                        UUID source, UUID destination, String sourceType, UUID sourceId,
                                        String key, String reason, UUID actorId, UUID reversalOf) {
        UUID id = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO stock_movements
                    (id,item_id,reel_id,movement_type,quantity_base,source_location_id,
                     destination_location_id,source_system,source_reference_id,idempotency_key,
                     reversal_of_id,reason,actor_account_id)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)
                """, id, itemId, reelId, type, quantity, source, destination,
                sourceType, sourceId, key, reversalOf, reason, actorId);
        return movement(id);
    }

    private BigDecimal available(UUID itemId, UUID locationId, UUID reelId) {
        BigDecimal onHand = jdbc.queryForObject("""
                SELECT COALESCE(SUM(
                    CASE WHEN destination_location_id = ? THEN quantity_base ELSE 0 END
                    - CASE WHEN source_location_id = ? THEN quantity_base ELSE 0 END), 0)
                FROM stock_movements
                WHERE item_id = ? AND (CAST(? AS uuid) IS NULL OR reel_id = ?)
                  AND (source_location_id = ? OR destination_location_id = ?)
                """, BigDecimal.class, locationId, locationId, itemId, reelId, reelId, locationId, locationId);
        BigDecimal reserved = jdbc.queryForObject("""
                SELECT COALESCE(SUM(quantity_base), 0) FROM stock_reservations
                WHERE item_id = ? AND location_id = ? AND status = 'ACTIVE'
                  AND (CAST(? AS uuid) IS NULL OR reel_id = ?)
                """, BigDecimal.class, itemId, locationId, reelId, reelId);
        return onHand.subtract(reserved);
    }

    private void lockItem(UUID itemId) {
        List<UUID> rows = jdbc.query("SELECT id FROM items WHERE id = ? AND active = TRUE FOR UPDATE",
                (rs, row) -> rs.getObject(1, UUID.class), itemId);
        if (rows.isEmpty()) throw new NotFoundException("Active item not found.");
    }

    private void requireLocation(UUID id) {
        if (id == null || !Boolean.TRUE.equals(jdbc.queryForObject(
                "SELECT EXISTS(SELECT 1 FROM storage_locations WHERE id = ? AND active = TRUE)",
                Boolean.class, id))) throw new NotFoundException("Active storage location not found.");
    }

    private void requireReelForItem(UUID reelId, UUID itemId) {
        if (reelId != null && !Boolean.TRUE.equals(jdbc.queryForObject(
                "SELECT EXISTS(SELECT 1 FROM stock_reels WHERE id = ? AND item_id = ?)",
                Boolean.class, reelId, itemId))) throw new NotFoundException("Reel does not belong to this item.");
    }

    private void requirePositive(BigDecimal quantity) {
        if (quantity == null || quantity.compareTo(BigDecimal.ZERO) <= 0) {
            throw new ConflictException("Quantity must be greater than zero.");
        }
    }

    private boolean matchesMovement(MovementView existing, UUID itemId, UUID reelId, String type,
                                    BigDecimal quantity, UUID source, UUID destination,
                                    String sourceType, UUID sourceId) {
        return existing.itemId().equals(itemId)
                && Objects.equals(existing.reelId(), reelId)
                && existing.movementType().equals(type)
                && existing.quantityBase().compareTo(quantity) == 0
                && Objects.equals(existing.sourceLocationId(), source)
                && Objects.equals(existing.destinationLocationId(), destination)
                && Objects.equals(existing.sourceType(), sourceType)
                && Objects.equals(existing.sourceId(), sourceId);
    }

    private MovementView findMovementByKey(String key) {
        List<UUID> ids = jdbc.query("SELECT id FROM stock_movements WHERE idempotency_key = ?",
                (rs, row) -> rs.getObject(1, UUID.class), key);
        return ids.isEmpty() ? null : movement(ids.getFirst());
    }

    private ReservationView findReservationByKey(String key) {
        List<UUID> ids = jdbc.query("SELECT id FROM stock_reservations WHERE idempotency_key = ?",
                (rs, row) -> rs.getObject(1, UUID.class), key);
        return ids.isEmpty() ? null : reservation(ids.getFirst());
    }

    private MovementView movement(UUID id) {
        List<MovementView> rows = jdbc.query("""
                SELECT id,item_id,reel_id,movement_type,quantity_base,source_location_id,
                       destination_location_id,source_system,source_reference_id,idempotency_key,
                       reason,actor_account_id,occurred_at
                FROM stock_movements WHERE id = ?
                """, (rs, row) -> new MovementView(rs.getObject("id", UUID.class),
                rs.getObject("item_id", UUID.class), rs.getObject("reel_id", UUID.class),
                rs.getString("movement_type"), rs.getBigDecimal("quantity_base"),
                rs.getObject("source_location_id", UUID.class), rs.getObject("destination_location_id", UUID.class),
                rs.getString("source_system"), rs.getObject("source_reference_id", UUID.class),
                rs.getString("idempotency_key"), rs.getString("reason"),
                rs.getObject("actor_account_id", UUID.class), rs.getTimestamp("occurred_at").toInstant()), id);
        if (rows.isEmpty()) throw new NotFoundException("Stock movement not found.");
        return rows.getFirst();
    }

    private ReservationView reservation(UUID id) {
        List<ReservationView> rows = jdbc.query("""
                SELECT id,item_id,reel_id,location_id,source_type,source_id,quantity_base,
                       status,idempotency_key,reason,created_by,created_at,closed_by,closed_at
                FROM stock_reservations WHERE id = ?
                """, (rs, row) -> new ReservationView(rs.getObject("id", UUID.class),
                rs.getObject("item_id", UUID.class), rs.getObject("reel_id", UUID.class),
                rs.getObject("location_id", UUID.class), rs.getString("source_type"),
                rs.getObject("source_id", UUID.class), rs.getBigDecimal("quantity_base"),
                rs.getString("status"), rs.getString("idempotency_key"), rs.getString("reason"),
                rs.getObject("created_by", UUID.class), rs.getTimestamp("created_at").toInstant(),
                rs.getObject("closed_by", UUID.class),
                rs.getTimestamp("closed_at") == null ? null : rs.getTimestamp("closed_at").toInstant()),
                id);
        if (rows.isEmpty()) throw new NotFoundException("Stock reservation not found.");
        return rows.getFirst();
    }

    private Map<String, Object> movementSnapshot(MovementView v) {
        return Map.of("itemId", v.itemId(), "type", v.movementType(), "quantityBase", v.quantityBase(),
                "sourceLocationId", String.valueOf(v.sourceLocationId()),
                "destinationLocationId", String.valueOf(v.destinationLocationId()));
    }

    private Map<String, Object> reservationSnapshot(ReservationView v) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("itemId", v.itemId()); result.put("locationId", v.locationId());
        result.put("quantityBase", v.quantityBase()); result.put("status", v.status());
        result.put("sourceType", v.sourceType()); result.put("sourceId", v.sourceId());
        return result;
    }

    public record IssueRequest(UUID itemId, UUID reelId, UUID sourceLocationId, BigDecimal quantityBase,
                               String sourceType, UUID sourceId, String idempotencyKey, String reason) {}
    public record TransferRequest(UUID itemId, UUID reelId, UUID sourceLocationId, UUID destinationLocationId,
                                  BigDecimal quantityBase, UUID sourceId, String idempotencyKey, String reason) {}
    public record ReservationRequest(UUID itemId, UUID reelId, UUID locationId, String sourceType,
                                     UUID sourceId, BigDecimal quantityBase, String idempotencyKey, String reason) {}
    public record AdjustmentRequest(UUID itemId, UUID reelId, UUID locationId, BigDecimal deltaBase,
                                    UUID sourceId, String idempotencyKey, String reason) {}
    public record StockBalanceView(UUID itemId, UUID locationId, BigDecimal onHandBase,
                                   BigDecimal reservedBase, BigDecimal availableBase) {}
    public record MovementView(UUID id, UUID itemId, UUID reelId, String movementType, BigDecimal quantityBase,
                               UUID sourceLocationId, UUID destinationLocationId, String sourceType,
                               UUID sourceId, String idempotencyKey, String reason, UUID actorId, Instant occurredAt) {}
    public record ReservationView(UUID id, UUID itemId, UUID reelId, UUID locationId, String sourceType,
                                  UUID sourceId, BigDecimal quantityBase, String status, String idempotencyKey,
                                  String reason, UUID createdBy, Instant createdAt, UUID closedBy, Instant closedAt) {}
}
