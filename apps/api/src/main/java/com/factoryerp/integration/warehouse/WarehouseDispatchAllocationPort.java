package com.factoryerp.integration.warehouse;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/** Warehouse-owned finished-box allocation and stock issue contract for Dispatch. */
public interface WarehouseDispatchAllocationPort {
    AllocationSnapshot allocate(UUID dispatchId, UUID itemId, UUID locationId, UUID actorId);
    AllocationSnapshot getAllocation(UUID dispatchId, String allocationReference);
    List<AllocatedBox> listAllocatedBoxes(UUID dispatchId, String allocationReference);
    AllocatedBox validateAllocatedBox(UUID dispatchId, String allocationReference, String boxCode);
    ReleaseSnapshot releaseAllocation(UUID dispatchId, String allocationReference, UUID actorId);
    ConsumptionSnapshot consumeAllocation(UUID dispatchId, String allocationReference,
                                           List<String> scannedBoxCodes, UUID actorId);

    record AllocationSnapshot(String allocationReference, UUID dispatchId, UUID itemId,
                              UUID locationId, BigDecimal allocatedQuantity, String status) {}
    record AllocatedBox(UUID boxId, String boxCode, UUID itemId, UUID locationId, String status) {}
    record ReleaseSnapshot(String releaseReference, int releasedBoxCount) {}
    record ConsumptionSnapshot(String issueReference, int issuedBoxCount, List<UUID> movementIds) {}
}
