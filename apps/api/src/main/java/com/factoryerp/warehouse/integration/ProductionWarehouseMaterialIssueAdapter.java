package com.factoryerp.warehouse.integration;

import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.warehouse.service.WarehouseService;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Component
public class ProductionWarehouseMaterialIssueAdapter implements ProductionWarehouseMaterialIssueLookup {
    private final WarehouseService warehouse;

    public ProductionWarehouseMaterialIssueAdapter(WarehouseService warehouse) {
        this.warehouse = warehouse;
    }

    @Override
    @Transactional(readOnly = true)
    public List<MaterialIssueSnapshot> listMaterialIssues(UUID jobCardId) {
        return warehouse.listMaterialIssues(jobCardId).stream().map(movement ->
                new MaterialIssueSnapshot(movement.id(), movement.itemId(), movement.itemCode(),
                        movement.movementType(), movement.quantity(), movement.reelId(),
                        movement.sourceLocationId(), movement.destinationLocationId(),
                        movement.sourceSystem(), movement.sourceRecordId(), movement.reason(),
                        movement.occurredAt())).toList();
    }
}
