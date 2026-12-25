package com.factoryerp.warehouse.integration;

import com.factoryerp.integration.warehouse.WarehouseMaintenanceSparePartPort;
import com.factoryerp.warehouse.service.WarehouseService;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.UUID;

@Component
public class WarehouseMaintenanceSparePartAdapter implements WarehouseMaintenanceSparePartPort {
    private final WarehouseService warehouse;

    public WarehouseMaintenanceSparePartAdapter(WarehouseService warehouse) {
        this.warehouse = warehouse;
    }

    @Override
    public List<ReelAvailability> listAvailableReels() {
        return warehouse.listAvailableMaintenanceSparePartReels().stream()
                .map(reel -> new ReelAvailability(reel.reelId(), reel.reelLabel(), reel.itemId(),
                        reel.itemCode(), reel.baseUnitCode(), reel.locationId(), reel.locationCode(),
                        reel.onHand(), reel.reserved(), reel.available()))
                .toList();
    }

    @Override
    public MovementSnapshot issueSparePart(SparePartIssueCommand command) {
        var movement = warehouse.issueSparePartToMaintenance(
                new WarehouseService.MaintenanceSparePartIssueRequest(
                        command.breakdownId(), command.reelId(), command.locationId(), command.quantity(),
                        command.idempotencyKey(), command.reason(), command.fifoOverrideReason()),
                command.actorAccountId());
        return snapshot(movement);
    }

    @Override
    public List<MovementSnapshot> listSparePartMovements(UUID breakdownId) {
        return warehouse.listMaintenanceSparePartMovements(breakdownId).stream()
                .map(WarehouseMaintenanceSparePartAdapter::snapshot).toList();
    }

    @Override
    public MovementSnapshot reverseSparePartIssue(UUID breakdownId, UUID movementId,
                                                    String reason, UUID actorAccountId) {
        return snapshot(warehouse.reverseMaintenanceSparePartIssue(
                breakdownId, movementId, reason, actorAccountId));
    }

    private static MovementSnapshot snapshot(WarehouseService.MovementView movement) {
        return new MovementSnapshot(movement.id(), movement.itemId(), movement.itemCode(),
                movement.movementType(), movement.quantity(), movement.reelId(),
                movement.sourceLocationId(), movement.sourceSystem(), movement.sourceRecordId(),
                movement.reason(), movement.occurredAt());
    }
}
