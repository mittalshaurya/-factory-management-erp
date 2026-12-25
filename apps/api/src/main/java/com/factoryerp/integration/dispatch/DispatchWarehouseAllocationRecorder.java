package com.factoryerp.integration.dispatch;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/** Dispatch-owned lookup and recorder for Warehouse allocation references. */
public interface DispatchWarehouseAllocationRecorder {
    Optional<DispatchShipmentReference> findShipment(UUID dispatchId);
    void recordWarehouseAllocation(UUID dispatchId, String allocationReference,
                                   BigDecimal allocatedQuantity, UUID actorId);

    record DispatchShipmentReference(UUID id, String dispatchReference, String status,
                                     BigDecimal plannedShipmentQuantity,
                                     String warehouseAllocationReference) {}
}
