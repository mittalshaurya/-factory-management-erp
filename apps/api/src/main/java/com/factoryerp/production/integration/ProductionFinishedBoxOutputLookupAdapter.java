package com.factoryerp.production.integration;

import com.factoryerp.integration.production.ProductionFinishedBoxOutputLookup;
import com.factoryerp.production.domain.ProductionBundle;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Service
public class ProductionFinishedBoxOutputLookupAdapter implements ProductionFinishedBoxOutputLookup {
    private final ProductionJobCardRepository jobs;
    private final ProductionBundleRepository bundles;
    private final JdbcTemplate jdbc;

    public ProductionFinishedBoxOutputLookupAdapter(ProductionJobCardRepository jobs,
            ProductionBundleRepository bundles, JdbcTemplate jdbc) {
        this.jobs = jobs;
        this.bundles = bundles;
        this.jdbc = jdbc;
    }

    @Override
    @Transactional
    public Optional<FinishedBoxOutputSnapshot> findByJobCardNumberForUpdate(String jobCardNumber) {
        return jobs.findByJobCardNumberForUpdate(jobCardNumber).map(job -> {
            long totalBundledBoxes = bundles.findByJobCardIdOrderByBundledAtDesc(job.getId()).stream()
                    .mapToLong(ProductionBundle::getTotalBoxes).sum();
            List<String> mappingValues = jdbc.query("""
                    SELECT specification_snapshot::jsonb #>> '{attributes,finishedGoodItemId}'
                    FROM production_job_cards
                    WHERE id = ?
                    """, (rs, row) -> rs.getString(1), job.getId());
            UUID mappedItem = null;
            if (!mappingValues.isEmpty() && mappingValues.getFirst() != null
                    && !mappingValues.getFirst().isBlank()) {
                try {
                    mappedItem = UUID.fromString(mappingValues.getFirst());
                } catch (IllegalArgumentException ignored) {
                    mappedItem = null;
                }
            }
            return new FinishedBoxOutputSnapshot(job.getId(), job.getJobCardNumber(),
                    job.getStatus(), totalBundledBoxes, mappedItem);
        });
    }
}
