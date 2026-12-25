package com.factoryerp.integration.dispatch;

import java.util.List;
import java.util.UUID;

/** Dispatch-owned hold command; shipment state and loading evidence remain Dispatch-owned. */
public interface DispatchSalesOrderCancellationPort {
    int placeCancellationHold(List<UUID> shipmentIds, UUID cancellationId, String reason, UUID actorId);
}
