package com.factoryerp.integration.production;

import java.util.Optional;

/** Read-only Production-to-Warehouse contract for finished-box output validation. */
public interface ProductionFinishedBoxOutputLookup {
    Optional<FinishedBoxOutputSnapshot> findByJobCardNumberForUpdate(String jobCardNumber);

    record FinishedBoxOutputSnapshot(
            java.util.UUID jobCardId, String jobCardNumber, String status, long bundledBoxCount,
            java.util.UUID finishedGoodItemId) {}
}
