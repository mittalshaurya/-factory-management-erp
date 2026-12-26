package com.factoryerp.production.integration;

import com.factoryerp.integration.production.ProductionFinishedBoxOutputLookup;
import com.factoryerp.production.domain.ProductionBundle;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.stereotype.Service;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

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
            java.util.UUID mappedItem = jdbc.query("""
                    SELECT CASE WHEN (specification_snapshot::jsonb #>> '{attributes,finishedGoodItemId}') ~*
                        '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
        });
    }
}

                        THEN (specification_snapshot::jsonb #>> '{attributes,finishedGoodItemId}')::uuid
                        ELSE NULL END
                    FROM production_job_cards WHERE id = ?
                    """, (rs, row) -> rs.getObject(1, java.util.UUID.class), job.getId())
                    .stream().findFirst().orElse(null);
            return new FinishedBoxOutputSnapshot(job.getId(), job.getJobCardNumber(),
                    job.getStatus(), totalBundledBoxes, mappedItem);
        });
    }
}
