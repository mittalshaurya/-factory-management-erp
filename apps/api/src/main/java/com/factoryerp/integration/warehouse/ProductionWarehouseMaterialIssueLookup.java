package com.factoryerp.integration.warehouse;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Read-only view of Warehouse reel issues and reversals linked to a Production Job Card. */
public interface ProductionWarehouseMaterialIssueLookup {
    List<MaterialIssueSnapshot> listMaterialIssues(UUID jobCardId);
    ReturnMovementSnapshot returnUnusedMaterial(UUID issueMovementId, UUID consumptionId, BigDecimal quantity, String reason, UUID actorId);
    record ReturnMovementSnapshot(UUID movementId, BigDecimal quantity) {}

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
            UUID reversalOfMovementId,
            String reason,
            Instant occurredAt) {
        public MaterialIssueSnapshot(UUID movementId,UUID itemId,String itemCode,String movementType,BigDecimal quantity,UUID reelId,UUID sourceLocationId,UUID destinationLocationId,String sourceSystem,UUID sourceRecordId,String reason,Instant occurredAt){this(movementId,itemId,itemCode,movementType,quantity,reelId,sourceLocationId,destinationLocationId,sourceSystem,sourceRecordId,null,reason,occurredAt);}
    }
}
