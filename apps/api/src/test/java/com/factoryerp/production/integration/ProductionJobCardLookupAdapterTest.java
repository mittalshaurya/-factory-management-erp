package com.factoryerp.production.integration;

import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.*;

class ProductionJobCardLookupAdapterTest {
    @Test
    void findsJobCardByItsExactNumberForOtherModules() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        UUID id = UUID.randomUUID();
        when(jobs.findByJobCardNumber("JOB-100")).thenReturn(Optional.of(job));
        when(job.getId()).thenReturn(id);
        when(job.getJobCardNumber()).thenReturn("JOB-100");
        when(job.getStatus()).thenReturn("IN_PROGRESS");

        var result = new ProductionJobCardLookupAdapter(jobs, jdbc)
                .findJobCardByNumber("JOB-100").orElseThrow();

        assertEquals(id, result.id());
        assertEquals("JOB-100", result.jobCardNumber());
        assertEquals("IN_PROGRESS", result.status());
    }

    @Test
    void blankJobCardNumberDoesNotQueryProduction() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);

        assertTrue(new ProductionJobCardLookupAdapter(jobs, jdbc)
                .findJobCardByNumber("  ").isEmpty());
        verifyNoInteractions(jobs, jdbc);
    }
}
