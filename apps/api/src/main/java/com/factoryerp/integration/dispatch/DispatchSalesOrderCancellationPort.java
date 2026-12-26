package com.factoryerp.integration.dispatch;

import java.util.List;
import java.util.UUID;

/** Dispatch-owned hold command; shipment state and loading evidence remain Dispatch-owned. */
public interface DispatchSalesOrderCancellationPort {
    DispatchHoldSnapshot placeCancellationHold(List<UUID> shipmentIds, List<String> salesOrderNumbers,
            UUID cancellationId, String reason, UUID actorId);

    void resolveCancellation(UUID cancellationId, String reason, UUID actorId);

    record DispatchHoldSnapshot(List<UUID> shipmentIds, int shipmentCount) {}
}
