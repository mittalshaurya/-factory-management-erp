package com.factoryerp.production.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.quality.ProductionJobCardQualityLookup;
import com.factoryerp.integration.maintenance.MaintenanceMachineAvailabilityLookup;
import com.factoryerp.integration.sales.SalesOrderProductionLookup;
import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.domain.ProductionBundle;
import com.factoryerp.production.repository.*;
import org.junit.jupiter.api.Test;

import java.util.Optional;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.*;

class ProductionQualityCompletionGateTest {
    @Test
    void finalCompletionIsBlockedWhenNoFinishedBoxesAreRegistered() {
        Fixture f = new Fixture();
        when(f.quality.findCompletionSnapshot("JC-QUALITY"))
                .thenReturn(new ProductionJobCardQualityLookup.CompletionSnapshot(0, 0, 0, 0, 0));

        assertThrows(ConflictException.class, () -> f.service.completeJobCard(f.jobId, f.actorId));
        verify(f.job, never()).complete();
        verifyNoInteractions(f.audit);
    }

    @Test
    void finalCompletionIsBlockedUntilEveryProductionBundleBoxIsRegistered() {
        Fixture f = new Fixture();
        when(f.quality.findCompletionSnapshot("JC-QUALITY"))
                .thenReturn(new ProductionJobCardQualityLookup.CompletionSnapshot(4, 4, 0, 0, 0));

        assertThrows(ConflictException.class, () -> f.service.completeJobCard(f.jobId, f.actorId));
        verify(f.job, never()).complete();
    }

    @Test
    void finalCompletionIsBlockedWhenAnyBoxHasNoQualityInspection() {
        Fixture f = new Fixture();
        when(f.quality.findCompletionSnapshot("JC-QUALITY"))
                .thenReturn(new ProductionJobCardQualityLookup.CompletionSnapshot(5, 4, 1, 0, 0));

        assertThrows(ConflictException.class, () -> f.service.completeJobCard(f.jobId, f.actorId));
        verify(f.job, never()).complete();
    }

    @Test
    void finalCompletionIsBlockedWhenLatestDispositionIsHeldOrRejected() {
        for (var snapshot : new ProductionJobCardQualityLookup.CompletionSnapshot[]{
                new ProductionJobCardQualityLookup.CompletionSnapshot(5, 4, 0, 1, 0),
                new ProductionJobCardQualityLookup.CompletionSnapshot(5, 4, 0, 0, 1)}) {
            Fixture f = new Fixture();
            when(f.quality.findCompletionSnapshot("JC-QUALITY")).thenReturn(snapshot);

            assertThrows(ConflictException.class, () -> f.service.completeJobCard(f.jobId, f.actorId));
            verify(f.job, never()).complete();
        }
    }

    @Test
    void finalCompletionIsAllowedOnlyWhenEveryFinishedBoxIsApproved() {
        Fixture f = new Fixture();
        when(f.quality.findCompletionSnapshot("JC-QUALITY"))
                .thenReturn(new ProductionJobCardQualityLookup.CompletionSnapshot(5, 5, 0, 0, 0));

        f.service.completeJobCard(f.jobId, f.actorId);

        verify(f.job).complete();
        verify(f.audit).record(eq(f.actorId), eq("JOB_CARD_COMPLETED"), eq("PRODUCTION_JOB_CARD"),
                eq(f.jobId), isNull(), anyMap(), anyMap());
    }

    private static final class Fixture {
        final ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        final CorrugatedWipBalanceRepository balances = mock(CorrugatedWipBalanceRepository.class);
        final CorrugatedWipMovementRepository movements = mock(CorrugatedWipMovementRepository.class);
        final ProductionStageRecordRepository stages = mock(ProductionStageRecordRepository.class);
        final ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        final ProductionBundle bundle = mock(ProductionBundle.class);
        final ProductionReworkRepository reworks = mock(ProductionReworkRepository.class);
        final AuditService audit = mock(AuditService.class);
        final ProductionWarehouseMaterialIssueLookup warehouse = mock(ProductionWarehouseMaterialIssueLookup.class);
        final SalesOrderProductionLookup sales = mock(SalesOrderProductionLookup.class);
        final ProductionJobCardQualityLookup quality = mock(ProductionJobCardQualityLookup.class);
        final MaintenanceMachineAvailabilityLookup maintenance = mock(MaintenanceMachineAvailabilityLookup.class);
        final ProductionMaterialPlanService materialPlans = mock(ProductionMaterialPlanService.class);
        final ProductionJobCard job = mock(ProductionJobCard.class);
        final UUID jobId = UUID.randomUUID();
        final UUID actorId = UUID.randomUUID();
        final ProductionService service = new ProductionService(jobs, balances, movements, stages, bundles,
                reworks, audit, warehouse, sales, quality, maintenance, materialPlans);

        Fixture() {
            when(jobs.findByIdForUpdate(jobId)).thenReturn(Optional.of(job));
            when(job.getId()).thenReturn(jobId);
            when(job.getJobCardNumber()).thenReturn("JC-QUALITY");
            when(job.getStatus()).thenReturn("IN_PROGRESS");
            when(job.isMaterialReady()).thenReturn(true);
            when(job.isSalesOrderReviewRequired()).thenReturn(false);
            when(bundles.findByJobCardIdOrderByBundledAtDesc(jobId)).thenReturn(List.of(bundle));
            when(bundle.getTotalBoxes()).thenReturn(5);
        }
    }
}