package com.factoryerp.integration.production;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/** Sales invokes this Production-owned hold command; Production retains Job Card/WIP ownership. */
public interface ProductionSalesOrderCancellationPort {
    ProductionHoldSnapshot placeCancellationHold(UUID salesOrderId, List<String> salesOrderNumbers,
            UUID cancellationId, String reason, UUID actorId);

    void resolveCancellation(UUID cancellationId, String decision, String reason, UUID actorId);

    record JobCardSnapshot(UUID id, String jobCardNumber, String priorStatus, BigDecimal availableWip) {}
    record ProductionHoldSnapshot(List<JobCardSnapshot> jobCards, boolean productionStarted,
                                  BigDecimal totalAvailableWip) {}
}
