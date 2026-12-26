package com.factoryerp.integration.warehouse;

import java.util.List;
import java.util.UUID;

/** Warehouse-owned non-allocatable holds for finished boxes and existing reservations. */
public interface WarehouseSalesOrderCancellationPort {
    WarehouseHoldSnapshot placeCancellationHold(UUID cancellationId, List<String> jobCardNumbers,
            List<UUID> dispatchShipmentIds, String reason, UUID actorId);

    void resolveCancellation(UUID cancellationId, String reason, UUID actorId);

    record WarehouseHoldSnapshot(int finishedBoxesHeld, int reservationsHeld) {}
}
