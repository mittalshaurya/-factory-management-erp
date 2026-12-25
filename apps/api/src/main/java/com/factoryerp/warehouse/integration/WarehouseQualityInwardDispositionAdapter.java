package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.quality.QualityInwardDispositionPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/** Warehouse-owned implementation of the Quality disposition port. */
@Service
public class WarehouseQualityInwardDispositionAdapter implements QualityInwardDispositionPort {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public WarehouseQualityInwardDispositionAdapter(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<PendingInwardReference> findPendingInward(UUID inwardId) {
        return jdbc.query("""
                SELECT wi.id, wi.goods_receipt_line_id, wi.item_id, i.item_code, i.name,
                       wi.checked_quantity, wi.checked_unit_id, u.code AS checked_unit_code
                FROM warehouse_inwards wi
                JOIN items i ON i.id = wi.item_id
                JOIN units_of_measure u ON u.id = wi.checked_unit_id
                WHERE wi.id = ? AND wi.status = 'AWAITING_QUALITY'
                """, (rs, row) -> new PendingInwardReference(
                rs.getObject("id", UUID.class),
                rs.getObject("goods_receipt_line_id", UUID.class),
                rs.getObject("item_id", UUID.class),
                rs.getString("item_code"),
                rs.getString("name"),
                rs.getBigDecimal("checked_quantity"),
                rs.getObject("checked_unit_id", UUID.class),
                rs.getString("checked_unit_code")), inwardId).stream().findFirst();
    }

    @Override
    @Transactional
    public void applyDisposition(UUID inwardId, UUID decisionId, String disposition,
                                 BigDecimal acceptedQuantity, UUID inspectorAccountId) {
        var rows = jdbc.query("""
                SELECT id, item_id, checked_quantity, checked_unit_id, location_id,
                       status, quality_decision_ref
                FROM warehouse_inwards
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new InwardForDisposition(
                rs.getObject("id", UUID.class),
                rs.getObject("item_id", UUID.class),
                rs.getBigDecimal("checked_quantity"),
                rs.getObject("checked_unit_id", UUID.class),
                rs.getObject("location_id", UUID.class),
                rs.getString("status"),
                rs.getObject("quality_decision_ref", UUID.class)), inwardId);

        if (rows.isEmpty()) throw new NotFoundException("Warehouse inward was not found.");
        InwardForDisposition inward = rows.getFirst();
        if (!"AWAITING_QUALITY".equals(inward.status()) || inward.qualityDecisionRef() != null) {
            throw new ConflictException("This Warehouse inward already has a Quality disposition.");
        }

        BigDecimal accepted = acceptedQuantity == null ? BigDecimal.ZERO : acceptedQuantity;
        if (accepted.signum() < 0 || accepted.compareTo(inward.checkedQuantity()) > 0) {
            throw new IllegalArgumentException("Accepted quantity must be between zero and the checked quantity.");
        }
        if ("ACCEPT".equals(disposition) && accepted.signum() <= 0) {
            throw new IllegalArgumentException("An accepted disposition requires a positive accepted quantity.");
        }
        if (!"ACCEPT".equals(disposition) && accepted.signum() != 0) {
            throw new IllegalArgumentException("Held or rejected inward quantities cannot be posted as accepted stock.");
        }

        String warehouseStatus = switch (disposition) {
            case "ACCEPT" -> "ACCEPTED";
            case "HOLD" -> "HELD";
            case "REJECT" -> "REJECTED";
            default -> throw new IllegalArgumentException("Unsupported Quality disposition.");
        };

        int updated = jdbc.update("""
                UPDATE warehouse_inwards
                SET status = ?, quality_decision_ref = ?
                WHERE id = ? AND status = 'AWAITING_QUALITY'
                  AND quality_decision_ref IS NULL
                """, warehouseStatus, decisionId, inwardId);
        if (updated != 1) throw new ConflictException("The Warehouse inward changed while Quality was recording its decision.");

        if ("ACCEPT".equals(disposition)) {
            BigDecimal factor = jdbc.query("""
                    SELECT factor_to_base
                    FROM item_unit_conversions
                    WHERE item_id = ? AND unit_id = ?
                    """, rs -> rs.next() ? rs.getBigDecimal(1) : null, inward.itemId(), inward.checkedUnitId());
            if (factor == null) {
                throw new ConflictException("No approved item conversion exists for the inward checked unit; stock was not posted.");
            }
            BigDecimal baseQuantity = accepted.multiply(factor).setScale(6, RoundingMode.HALF_UP);
            if (baseQuantity.signum() <= 0) {
                throw new IllegalArgumentException("Accepted quantity rounds to zero in the item's base unit.");
            }
            var trackedReels = jdbc.query("""
                    SELECT id, initial_quantity
                    FROM warehouse_stock_reels
                    WHERE inward_id = ?
                    ORDER BY created_at, id
                    """, (rs, row) -> new ReelForDisposition(
                    rs.getObject("id", UUID.class), rs.getBigDecimal("initial_quantity")), inwardId);
            if (trackedReels.isEmpty()) {
                jdbc.update("""
                        INSERT INTO warehouse_stock_movements
                            (id, item_id, movement_type, quantity, destination_location_id,
                             source_system, source_record_id, idempotency_key, reason, actor_account_id)
                        VALUES (?, ?, 'INWARD', ?, ?, 'QUALITY_INWARD', ?, ?, ?, ?)
                        """,
                        UUID.randomUUID(), inward.itemId(), baseQuantity, inward.locationId(),
                        inwardId, "quality-inward:" + decisionId,
                        "Accepted by Quality inspection " + decisionId, inspectorAccountId);
            } else {
                BigDecimal reelTotal = trackedReels.stream().map(ReelForDisposition::quantity)
                        .reduce(BigDecimal.ZERO, BigDecimal::add);
                if (baseQuantity.compareTo(reelTotal) != 0) {
                    throw new ConflictException("A reel-tracked inward must be accepted as the full registered reel total. Partial acceptance requires per-reel Quality disposition.");
                }
                for (ReelForDisposition reel : trackedReels) {
                    jdbc.update("""
                            INSERT INTO warehouse_stock_movements
                                (id, item_id, reel_id, movement_type, quantity, destination_location_id,
                                 source_system, source_record_id, idempotency_key, reason, actor_account_id)
                            VALUES (?, ?, ?, 'INWARD', ?, ?, 'QUALITY_INWARD', ?, ?, ?, ?)
                            """,
                            UUID.randomUUID(), inward.itemId(), reel.id(), reel.quantity(),
                            inward.locationId(), inwardId,
                            "quality-inward:" + decisionId + ":" + reel.id(),
                            "Accepted by Quality inspection " + decisionId, inspectorAccountId);
                }
            }
        }

        audit.record(inspectorAccountId, "WAREHOUSE_INWARD_QUALITY_DISPOSITION_APPLIED",
                "WAREHOUSE_INWARD", inwardId, null,
                Map.of("status", "AWAITING_QUALITY"),
                Map.of("status", warehouseStatus, "qualityDecisionId", decisionId.toString(),
                        "acceptedQuantity", accepted.toPlainString()));
    }

    private record ReelForDisposition(UUID id, BigDecimal quantity) {}

    private record InwardForDisposition(UUID id, UUID itemId, BigDecimal checkedQuantity,
                                        UUID checkedUnitId, UUID locationId, String status,
                                        UUID qualityDecisionRef) {}
}
