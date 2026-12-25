package com.factoryerp.production.integration;

import com.factoryerp.integration.production.ProductionJobCardLookup;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Production-owned adapter; Warehouse never reads Production tables directly. */
@Service
public class ProductionJobCardLookupAdapter implements ProductionJobCardLookup {
    private final ProductionJobCardRepository jobs;

    public ProductionJobCardLookupAdapter(ProductionJobCardRepository jobs) {
        this.jobs = jobs;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<JobCardReference> findJobCard(UUID jobCardId) {
        return jobs.findById(jobCardId).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId()));
    }

    @Override
    @Transactional
    public Optional<JobCardReference> findJobCardForUpdate(UUID jobCardId) {
        return jobs.findByIdForUpdate(jobCardId).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId()));
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<JobCardReference> findJobCardByNumber(String jobCardNumber) {
        if (jobCardNumber == null || jobCardNumber.isBlank()) return Optional.empty();
        return jobs.findByJobCardNumber(jobCardNumber.trim()).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId()));
    }

    @Override
    @Transactional(readOnly = true)
    public java.util.List<JobCardReference> findIssueableJobCards() {
        return jobs.findAllByStatusInOrderByCreatedAtDesc(java.util.List.of("PLANNED", "IN_PROGRESS"))
                .stream().map(job -> new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId()))
                .toList();
    }
}
