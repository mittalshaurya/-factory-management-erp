package com.factoryerp.production.domain;

import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import static org.junit.jupiter.api.Assertions.*;

class ProductionRulesTest {
    @Test void standardRoutingAllowsOnlyTheNextStage() {
        assertTrue(ProductionRules.canAdvance(ProductionStage.CORRUGATION, ProductionStage.PRINTING_SLOTTING));
        assertTrue(ProductionRules.canAdvance(ProductionStage.PRINTING_SLOTTING, ProductionStage.PASTING_GLUING));
        assertTrue(ProductionRules.canAdvance(ProductionStage.PASTING_GLUING, ProductionStage.BUNDLING));
        assertFalse(ProductionRules.canAdvance(ProductionStage.CORRUGATION, ProductionStage.PASTING_GLUING));
    }

    @Test void printingIssueDeductsCombinedWipAndRejectsNegativeBalance() {
        assertEquals(new BigDecimal("1250"), ProductionRules.remainingWip(new BigDecimal("2000"), new BigDecimal("750")));
        assertThrows(IllegalArgumentException.class,
                () -> ProductionRules.remainingWip(new BigDecimal("200"), new BigDecimal("201")));
    }

    @Test void wipQuantitiesMustBePositive() {
        assertThrows(IllegalArgumentException.class,
                () -> ProductionRules.remainingWip(new BigDecimal("200"), BigDecimal.ZERO));
        assertThrows(IllegalArgumentException.class,
                () -> ProductionRules.remainingWip(new BigDecimal("-1"), BigDecimal.ONE));
    }

    @Test void bundleCountIsExactlyTwentyFiveBoxesPerBundle() {
        assertEquals(4, ProductionRules.bundleCountForBoxes(100));
        assertThrows(IllegalArgumentException.class, () -> ProductionRules.bundleCountForBoxes(99));
    }

    @Test void completionRequiresStagesReconciliationAndQualityClearance() {
        assertFalse(ProductionRules.mayCompleteJob(false, true, true));
        assertFalse(ProductionRules.mayCompleteJob(true, false, true));
        assertFalse(ProductionRules.mayCompleteJob(true, true, false));
        assertTrue(ProductionRules.mayCompleteJob(true, true, true));
    }

    @Test void stageRunsRetainActualOperationDateRatherThanJobCreationDate() {
        LocalDate operationDate = LocalDate.of(2026, 12, 22);
        ProductionStageRun run = new ProductionStageRun(ProductionStage.CORRUGATION, operationDate,
                new BigDecimal("20000"), BigDecimal.ZERO, "SHEETS");
        assertEquals(operationDate, run.operationDate());
        assertEquals(new BigDecimal("20000"), run.outputQuantity());
    }

    @Test void reconciliationRejectsOutputPlusWasteExceedingInput() {
        assertTrue(ProductionRules.isReconciled(new BigDecimal("1000"), new BigDecimal("950"), new BigDecimal("50")));
        assertFalse(ProductionRules.isReconciled(new BigDecimal("1000"), new BigDecimal("950"), new BigDecimal("51")));
    }

    @Test void reworkMustRetainOriginalJobReference() {
        assertThrows(IllegalArgumentException.class,
                () -> new ReworkReference(null, "DEFECT-1", new BigDecimal("25")));
        assertEquals("JOB-10", new ReworkReference("JOB-10", "DEFECT-1", new BigDecimal("25")).jobCardReference());
    }

    @Test void bundleCountCannotOverflowTheStoredBoxTotal() {
        assertThrows(IllegalArgumentException.class,
                () -> new ProductionBundle(UUID.randomUUID(), 85_899_346, UUID.randomUUID()));
    }
}
