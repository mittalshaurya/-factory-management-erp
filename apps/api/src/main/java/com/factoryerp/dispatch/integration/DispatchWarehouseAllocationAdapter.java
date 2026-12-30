package com.factoryerp.dispatch.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.dispatch.persistence.DispatchShipment;
import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.integration.dispatch.DispatchWarehouseAllocationRecorder;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.Map;
import java.util.UUID;

/** Dispatch-owned adapter for Warehouse to record its allocation snapshot. */
@Service
public class DispatchWarehouseAllocationAdapter implements DispatchWarehouseAllocationRecorder {
    private final DispatchShipmentRepository shipments;
    private final UserAccountRepository accounts;
    private final AuditService audit;

    public DispatchWarehouseAllocationAdapter(DispatchShipmentRepository shipments,
            UserAccountRepository accounts, AuditService audit) {
        this.shipments = shipments;
        this.accounts = accounts;
        this.audit = audit;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<DispatchShipmentReference> findShipment(UUID dispatchId) {
        return shipments.findById(dispatchId).map(shipment -> new DispatchShipmentReference(
                shipment.getId(), shipment.getDispatchReference(), shipment.getStatus().name(),
                shipment.getSalesOrderReference(), shipment.getCustomerReference(), shipment.getProductReference(),
                shipment.getPlannedShipmentQuantity(), shipment.getWarehouseAllocationReference()));
    }


    @Override
    @Transactional
    public Optional<DispatchShipmentReference> findShipmentForUpdate(UUID dispatchId) {
        return shipments.findByIdForUpdate(dispatchId).filter(shipment -> shipment.getCancellationHoldId() == null).map(shipment -> new DispatchShipmentReference(
                shipment.getId(), shipment.getDispatchReference(), shipment.getStatus().name(),
                shipment.getSalesOrderReference(), shipment.getCustomerReference(), shipment.getProductReference(),
                shipment.getPlannedShipmentQuantity(), shipment.getWarehouseAllocationReference()));
    }

    @Override
    @Transactional(readOnly = true)
    public java.util.List<DispatchShipmentReference> listAllocatableShipments() {
        return shipments.findAllByStatusAndWarehouseAllocationReferenceIsNullOrderByCreatedAtDesc(
                DispatchShipment.Status.ASSIGNED).stream().filter(shipment -> shipment.getCancellationHoldId() == null).map(shipment -> new DispatchShipmentReference(
                shipment.getId(), shipment.getDispatchReference(), shipment.getStatus().name(),
                shipment.getSalesOrderReference(), shipment.getCustomerReference(), shipment.getProductReference(),
                shipment.getPlannedShipmentQuantity(), shipment.getWarehouseAllocationReference())).toList();
    }

    @Override
    @Transactional
    public void recordWarehouseReallocation(UUID dispatchId, String previousAllocationReference,
            String newAllocationReference, BigDecimal allocatedQuantity, UUID actorId) {
        DispatchShipment shipment = shipments.findByIdForUpdate(dispatchId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new IllegalArgumentException("Acting account not found"));
        shipment.replaceWarehouseAllocation(previousAllocationReference, newAllocationReference, allocatedQuantity, actor);
        shipments.save(shipment);
        audit.record(actorId, "DISPATCH_WAREHOUSE_ALLOCATION_REPLACED", "DISPATCH_SHIPMENT", dispatchId,
                "Warehouse released the previous reservation set and allocated the approved revised quantity",
                Map.of("warehouseAllocationReference", previousAllocationReference),
                Map.of("warehouseAllocationReference", newAllocationReference,
                        "warehouseAllocatedQuantity", allocatedQuantity.toPlainString()));
    }

    @Override
    @Transactional
    public void recordWarehouseAllocation(UUID dispatchId, String allocationReference,
            BigDecimal allocatedQuantity, UUID actorId) {
        DispatchShipment shipment = shipments.findByIdForUpdate(dispatchId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new IllegalArgumentException("Acting account not found"));
        String previous = shipment.getWarehouseAllocationReference();
        shipment.recordWarehouseAllocation(allocationReference, allocatedQuantity, actor);
        shipments.save(shipment);
        audit.record(actorId, "DISPATCH_WAREHOUSE_ALLOCATION_RECORDED", "DISPATCH_SHIPMENT", dispatchId,
                null, java.util.Map.of("warehouseAllocationReference", previous == null ? "" : previous),
                java.util.Map.of("warehouseAllocationReference", allocationReference,
                        "warehouseAllocatedQuantity", allocatedQuantity.toPlainString()));
    }
}
