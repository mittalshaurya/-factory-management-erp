package com.factoryerp.integration.dispatch;

import java.util.UUID;

/** Sales requests cancellation of a shipment through Dispatch, which owns the shipment and Warehouse release. */
public interface DispatchSalesRequestCancellationPort {
    void cancelShipmentForSalesRequest(UUID requestId, String cancellationReference,
                                       String reason, UUID actorId, String actorRole);
}
