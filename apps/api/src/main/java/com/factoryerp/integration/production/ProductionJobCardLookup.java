package com.factoryerp.integration.production;

import java.util.Optional;
import java.util.UUID;

/** Read-only Production-to-Warehouse contract for validating Job Card references. */
public interface ProductionJobCardLookup {
    Optional<JobCardReference> findJobCard(UUID jobCardId);
    java.util.List<JobCardReference> findIssueableJobCards();

    record JobCardReference(UUID id, String jobCardNumber, String status) {}
}
