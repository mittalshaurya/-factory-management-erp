package com.factoryerp.integration.maintenance;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Read-only Maintenance-owned machine availability lookup consumed by Production. */
public interface MaintenanceMachineAvailabilityLookup {
    Optional<BlockingMachineConditionSnapshot> findBlockingCondition(String machineReference);

    record BlockingMachineConditionSnapshot(
            UUID recordId,
            String machineReference,
            String conditionType,
            String status,
            String description,
            Instant occurredAt) {}
}
