package com.factoryerp.integration.dispatch;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Read-only Dispatch-owned snapshot used by Sales to validate customer delivery confirmation. */
public interface DispatchDeliveryLookup {
    Optional<DispatchDeliverySnapshot> findShipment(UUID shipmentId);

    record DispatchDeliverySnapshot(
            UUID shipmentId,
            String dispatchReference,
            String status,
            BigDecimal actualLoadedQuantity,
            Instant factoryExitAt,
            String transporterDeliveryStatus) {}
}
