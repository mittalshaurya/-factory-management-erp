package com.factoryerp.integration.warehouse;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Maintenance-facing commands and read views; Warehouse remains the stock owner. */
public interface WarehouseMaintenanceSparePartPort {
    List<ReelAvailability> listAvailableReels();
    MovementSnapshot issueSparePart(SparePartIssueCommand command);
    List<MovementSnapshot> listSparePartMovements(UUID breakdownId);
    MovementSnapshot reverseSparePartIssue(UUID breakdownId, UUID movementId, String reason, UUID actorAccountId);

    record ReelAvailability(
            UUID reelId, String reelLabel, UUID itemId, String itemCode, String baseUnitCode,
            UUID locationId, String locationCode, BigDecimal onHand, BigDecimal reserved, BigDecimal available) {}

    record SparePartIssueCommand(
            UUID breakdownId, UUID reelId, UUID locationId, BigDecimal quantity,
            String idempotencyKey, String reason, String fifoOverrideReason, UUID actorAccountId) {}

    record MovementSnapshot(
            UUID movementId, UUID itemId, String itemCode, String movementType, BigDecimal quantity,
            UUID reelId, UUID locationId, String sourceSystem, UUID sourceRecordId,
            String reason, Instant occurredAt) {}
}
