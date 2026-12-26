package com.factoryerp.integration.dispatch;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/** Dispatch-owned lookup and recorder for Warehouse allocation references. */
public interface DispatchWarehouseAllocationRecorder {
    Optional<DispatchShipmentReference> findShipment(UUID dispatchId);
    Optional<DispatchShipmentReference> findShipmentForUpdate(UUID dispatchId);
    java.util.List<DispatchShipmentReference> listAllocatableShipments();
    void recordWarehouseAllocation(UUID dispatchId, String allocationReference,
                                   BigDecimal allocatedQuantity, UUID actorId);
    void recordWarehouseReallocation(UUID dispatchId, String previousAllocationReference,
                                     String newAllocationReference, BigDecimal allocatedQuantity, UUID actorId);

    record DispatchShipmentReference(UUID id, String dispatchReference, String status,
                                     String salesOrderReference, String customerReference, String productReference,
                                     BigDecimal plannedShipmentQuantity,
                                     String warehouseAllocationReference) {}
}
