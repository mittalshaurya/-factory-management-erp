package com.factoryerp.production.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.maintenance.MaintenanceMachineAvailabilityLookup;
import com.factoryerp.integration.quality.ProductionJobCardQualityLookup;
import com.factoryerp.integration.sales.SalesOrderProductionLookup;
import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.domain.ProductionStage;
import com.factoryerp.production.domain.ProductionStageRecord;
import com.factoryerp.production.repository.CorrugatedWipBalanceRepository;
import com.factoryerp.production.repository.CorrugatedWipMovementRepository;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import com.factoryerp.production.repository.ProductionReworkRepository;
import com.factoryerp.production.repository.ProductionStageRecordRepository;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class ProductionMachineAvailabilityTest {
    @Test
    void openMaintenanceBreakdownBlocksProductionStageBeforeAnyStageWrite() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        CorrugatedWipBalanceRepository balances = mock(CorrugatedWipBalanceRepository.class);
        CorrugatedWipMovementRepository movements = mock(CorrugatedWipMovementRepository.class);
        ProductionStageRecordRepository stages = mock(ProductionStageRecordRepository.class);
        ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        ProductionReworkRepository reworks = mock(ProductionReworkRepository.class);
        AuditService audit = mock(AuditService.class);
        ProductionWarehouseMaterialIssueLookup warehouse = mock(ProductionWarehouseMaterialIssueLookup.class);
        SalesOrderProductionLookup sales = mock(SalesOrderProductionLookup.class);
        MaintenanceMachineAvailabilityLookup maintenance = mock(MaintenanceMachineAvailabilityLookup.class);
        ProductionMaterialPlanService materialPlans = mock(ProductionMaterialPlanService.class);
        ProductionJobCardQualityLookup quality = mock(ProductionJobCardQualityLookup.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        UUID jobId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        String machine = "Corrugator-01";

        when(jobs.findByIdForUpdate(jobId)).thenReturn(Optional.of(job));
        when(job.isMaterialReady()).thenReturn(true);
        when(job.getQuantityUnit()).thenReturn("BOX");
        when(maintenance.findBlockingCondition(machine)).thenReturn(Optional.of(
                new MaintenanceMachineAvailabilityLookup.BlockingMachineConditionSnapshot(
                        UUID.randomUUID(), "corrugator-01", "OPEN_BREAKDOWN", "IN_PROGRESS",
                        "Open Maintenance breakdown: IN_PROGRESS", Instant.parse("2026-12-25T08:00:00Z"))));

        ProductionService service = new ProductionService(jobs, balances, movements, stages, bundles,
                reworks, audit, warehouse, sales, quality, maintenance, materialPlans);

        assertThrows(ConflictException.class, () -> service.recordStage(jobId, ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 25), machine, "DAY", BigDecimal.TEN,
                new BigDecimal("8"), new BigDecimal("2"), "BOX", actorId));

        verify(stages, never()).save(any(ProductionStageRecord.class));
        verifyNoInteractions(audit);
    }

    @Test
    void productionStageCanBeRecordedWhenMaintenanceHasNoOpenBreakdown() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        CorrugatedWipBalanceRepository balances = mock(CorrugatedWipBalanceRepository.class);
        CorrugatedWipMovementRepository movements = mock(CorrugatedWipMovementRepository.class);
        ProductionStageRecordRepository stages = mock(ProductionStageRecordRepository.class);
        ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        ProductionReworkRepository reworks = mock(ProductionReworkRepository.class);
        AuditService audit = mock(AuditService.class);
        ProductionWarehouseMaterialIssueLookup warehouse = mock(ProductionWarehouseMaterialIssueLookup.class);
        SalesOrderProductionLookup sales = mock(SalesOrderProductionLookup.class);
        MaintenanceMachineAvailabilityLookup maintenance = mock(MaintenanceMachineAvailabilityLookup.class);
        ProductionMaterialPlanService materialPlans = mock(ProductionMaterialPlanService.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        UUID jobId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        String machine = "Corrugator-01";

        when(jobs.findByIdForUpdate(jobId)).thenReturn(Optional.of(job));
        when(job.isMaterialReady()).thenReturn(true);
        when(job.getQuantityUnit()).thenReturn("BOX");
        when(maintenance.findBlockingCondition(machine)).thenReturn(Optional.empty());
        when(stages.save(any(ProductionStageRecord.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        ProductionService service = new ProductionService(jobs, balances, movements, stages, bundles,
                reworks, audit, warehouse, sales, mock(ProductionJobCardQualityLookup.class), maintenance, materialPlans);

        ProductionStageRecord result = service.recordStage(jobId, ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 25), machine, "DAY", BigDecimal.TEN,
                new BigDecimal("8"), new BigDecimal("2"), "BOX", actorId);

        assertNotNull(result);
        verify(stages).save(any(ProductionStageRecord.class));
        verify(maintenance).findBlockingCondition(machine);
    }

    @Test
    void legacyStageWithoutMachineReferenceDoesNotQueryMaintenance() {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        CorrugatedWipBalanceRepository balances = mock(CorrugatedWipBalanceRepository.class);
        CorrugatedWipMovementRepository movements = mock(CorrugatedWipMovementRepository.class);
        ProductionStageRecordRepository stages = mock(ProductionStageRecordRepository.class);
        ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        ProductionReworkRepository reworks = mock(ProductionReworkRepository.class);
        AuditService audit = mock(AuditService.class);
        ProductionWarehouseMaterialIssueLookup warehouse = mock(ProductionWarehouseMaterialIssueLookup.class);
        SalesOrderProductionLookup sales = mock(SalesOrderProductionLookup.class);
        MaintenanceMachineAvailabilityLookup maintenance = mock(MaintenanceMachineAvailabilityLookup.class);
        ProductionMaterialPlanService materialPlans = mock(ProductionMaterialPlanService.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        UUID jobId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();

        when(jobs.findByIdForUpdate(jobId)).thenReturn(Optional.of(job));
        when(job.isMaterialReady()).thenReturn(true);
        when(job.getQuantityUnit()).thenReturn("BOX");
        when(stages.save(any(ProductionStageRecord.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        ProductionService service = new ProductionService(jobs, balances, movements, stages, bundles,
                reworks, audit, warehouse, sales, mock(ProductionJobCardQualityLookup.class), maintenance, materialPlans);

        ProductionStageRecord result = service.recordStage(jobId, ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 25), null, "DAY", BigDecimal.TEN,
                new BigDecimal("8"), new BigDecimal("2"), "BOX", actorId);

        assertNotNull(result);
        verifyNoInteractions(maintenance);
    }
    @Test
    void inactiveRegisteredMachineBlocksProductionStage() {
        assertMachineConditionBlocks("MACHINE_INACTIVE", "INACTIVE",
                "Machine is administratively inactive.");
    }

    @Test
    void unresolvedFailedPreventiveInspectionBlocksProductionStage() {
        assertMachineConditionBlocks("PREVENTIVE_INSPECTION_FAILED", "FAIL",
                "Preventive inspection failed: Hydraulic pressure inspection");
    }

    private void assertMachineConditionBlocks(String conditionType, String status, String description) {
        ProductionJobCardRepository jobs = mock(ProductionJobCardRepository.class);
        CorrugatedWipBalanceRepository balances = mock(CorrugatedWipBalanceRepository.class);
        CorrugatedWipMovementRepository movements = mock(CorrugatedWipMovementRepository.class);
        ProductionStageRecordRepository stages = mock(ProductionStageRecordRepository.class);
        ProductionBundleRepository bundles = mock(ProductionBundleRepository.class);
        ProductionReworkRepository reworks = mock(ProductionReworkRepository.class);
        AuditService audit = mock(AuditService.class);
        ProductionWarehouseMaterialIssueLookup warehouse = mock(ProductionWarehouseMaterialIssueLookup.class);
        SalesOrderProductionLookup sales = mock(SalesOrderProductionLookup.class);
        MaintenanceMachineAvailabilityLookup maintenance = mock(MaintenanceMachineAvailabilityLookup.class);
        ProductionMaterialPlanService materialPlans = mock(ProductionMaterialPlanService.class);
        ProductionJobCard job = mock(ProductionJobCard.class);
        UUID jobId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        String machine = "Corrugator-01";

        when(jobs.findByIdForUpdate(jobId)).thenReturn(Optional.of(job));
        when(job.isMaterialReady()).thenReturn(true);
        when(job.getQuantityUnit()).thenReturn("BOX");
        when(maintenance.findBlockingCondition(machine)).thenReturn(Optional.of(
                new MaintenanceMachineAvailabilityLookup.BlockingMachineConditionSnapshot(
                        UUID.randomUUID(), machine, conditionType, status, description,
                        Instant.parse("2026-12-25T08:00:00Z"))));

        ProductionService service = new ProductionService(jobs, balances, movements, stages, bundles,
                reworks, audit, warehouse, sales, mock(ProductionJobCardQualityLookup.class),
                maintenance, materialPlans);

        assertThrows(ConflictException.class, () -> service.recordStage(jobId, ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 25), machine, "DAY", BigDecimal.TEN,
                new BigDecimal("8"), new BigDecimal("2"), "BOX", actorId));
        verify(stages, never()).save(any(ProductionStageRecord.class));
        verifyNoInteractions(audit);
    }

}