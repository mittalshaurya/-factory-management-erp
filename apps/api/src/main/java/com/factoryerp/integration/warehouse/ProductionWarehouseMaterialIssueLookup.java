package com.factoryerp.integration.warehouse;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Read-only view of Warehouse reel issues and reversals linked to a Production Job Card. */
public interface ProductionWarehouseMaterialIssueLookup {
    List<MaterialIssueSnapshot> listMaterialIssues(UUID jobCardId);

    record MaterialIssueSnapshot(
            UUID movementId,
            UUID itemId,
            String itemCode,
            String movementType,
            BigDecimal quantity,
            UUID reelId,
            UUID sourceLocationId,
            UUID destinationLocationId,
            String sourceSystem,
            UUID sourceRecordId,
            String reason,
            Instant occurredAt) {}
}
