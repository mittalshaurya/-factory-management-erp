package com.factoryerp.integration.maintenance;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Read-only Maintenance-owned machine availability lookup consumed by Production. */
public interface MaintenanceMachineAvailabilityLookup {
    Optional<BlockingBreakdownSnapshot> findBlockingBreakdown(String machineReference);

    record BlockingBreakdownSnapshot(
            UUID breakdownId,
            String machineReference,
            String status,
            Instant reportedAt) {}
}
