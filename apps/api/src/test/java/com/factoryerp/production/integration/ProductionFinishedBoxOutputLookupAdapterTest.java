package com.factoryerp.production.integration;

import com.factoryerp.production.domain.ProductionBundle;
import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.*;

class ProductionFinishedBoxOutputLookupAdapterTest {
    @Test
    void returnsTheRecordedBoxOutputForTheLockedJobCard() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        ProductionBundle first = mock(ProductionBundle.class);
        ProductionBundle second = mock(ProductionBundle.class);
        UUID jobId = UUID.randomUUID();
        when(jobs.findByJobCardNumberForUpdate("JOB-100")).thenReturn(Optional.of(job));
        when(job.getId()).thenReturn(jobId);
        when(job.getJobCardNumber()).thenReturn("JOB-100");
        when(job.getStatus()).thenReturn("IN_PROGRESS");
        when(bundles.findByJobCardIdOrderByBundledAtDesc(jobId)).thenReturn(List.of(first, second));
        when(first.getTotalBoxes()).thenReturn(25);
        when(second.getTotalBoxes()).thenReturn(50);

        var result = new ProductionFinishedBoxOutputLookupAdapter(jobs, bundles, jdbc)
                .findByJobCardNumberForUpdate("JOB-100").orElseThrow();

        assertEquals(jobId, result.jobCardId());
        assertEquals("JOB-100", result.jobCardNumber());
        assertEquals("IN_PROGRESS", result.status());
        assertEquals(75L, result.bundledBoxCount());
        verify(jobs).findByJobCardNumberForUpdate("JOB-100");
    }
}
