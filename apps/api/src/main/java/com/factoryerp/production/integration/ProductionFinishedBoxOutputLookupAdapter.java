package com.factoryerp.production.integration;

import com.factoryerp.integration.production.ProductionFinishedBoxOutputLookup;
import com.factoryerp.production.domain.ProductionBundle;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

@Service
public class ProductionFinishedBoxOutputLookupAdapter implements ProductionFinishedBoxOutputLookup {
    private final ProductionJobCardRepository jobs;
    private final ProductionBundleRepository bundles;

    public ProductionFinishedBoxOutputLookupAdapter(ProductionJobCardRepository jobs,
                                                    ProductionBundleRepository bundles) {
        this.jobs = jobs;
        this.bundles = bundles;
    }

    @Override
    @Transactional
    public Optional<FinishedBoxOutputSnapshot> findByJobCardNumberForUpdate(String jobCardNumber) {
        return jobs.findByJobCardNumberForUpdate(jobCardNumber).map(job -> {
            long totalBundledBoxes = bundles.findByJobCardIdOrderByBundledAtDesc(job.getId()).stream()
                    .mapToLong(ProductionBundle::getTotalBoxes).sum();
            return new FinishedBoxOutputSnapshot(job.getId(), job.getJobCardNumber(),
                    job.getStatus(), totalBundledBoxes);
        });
    }
}
