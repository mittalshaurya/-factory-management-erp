package com.factoryerp.production.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class ProductionJobCardCompletionStateTest {
    private ProductionJobCard job() {
        return new ProductionJobCard("JC-STATE", "SO-STATE", "SPEC-v1",
                "Approved specification snapshot", new BigDecimal("100"), "BOX");
    }

    @Test
    void cannotCompleteBeforeProductionHasStarted() {
        ProductionJobCard job = job();
        job.confirmMaterialReady();

        assertThrows(IllegalStateException.class, job::complete);
        assertEquals("PLANNED", job.getStatus());
    }

    @Test
    void finalCompletionRequiresInProgressAndChangesOnlyTheJobCardStatus() {
        ProductionJobCard job = job();
        job.confirmMaterialReady();
        job.markInProgress();

        job.complete();

        assertEquals("COMPLETED", job.getStatus());
    }

    @Test
    void cannotResumeACompletedJobCard() {
        ProductionJobCard job = job();
        job.confirmMaterialReady();
        job.markInProgress();
        job.complete();

        assertThrows(IllegalStateException.class, job::markInProgress);
    }
}
