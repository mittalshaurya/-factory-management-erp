package com.factoryerp.integration.production;

import java.util.Optional;
import java.util.UUID;

/** Read-only Production Job Card reference contract for cross-module validation and lookup. */
public interface ProductionJobCardLookup {
    Optional<JobCardReference> findJobCard(UUID jobCardId);
    Optional<JobCardReference> findJobCardForUpdate(UUID jobCardId);
    Optional<JobCardReference> findJobCardByNumber(String jobCardNumber);
    java.util.List<JobCardReference> findIssueableJobCards();
    Optional<MaterialRequirement> findMaterialRequirement(UUID jobCardId, UUID rawMaterialItemId);

    record JobCardReference(UUID id, String jobCardNumber, String status, UUID cancellationHoldId, boolean materialReady, boolean salesOrderReviewRequired) {}
    record MaterialRequirement(UUID rawMaterialItemId, java.math.BigDecimal plannedQuantity, String unitCode) {}
}
