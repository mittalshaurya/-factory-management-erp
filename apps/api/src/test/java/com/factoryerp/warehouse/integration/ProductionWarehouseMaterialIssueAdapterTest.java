package com.factoryerp.warehouse.integration;

import com.factoryerp.warehouse.service.WarehouseService;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class ProductionWarehouseMaterialIssueAdapterTest {
    @Test
    void exposesWarehouseReelIssuesAndReversalsToProduction() {
        WarehouseService warehouse = mock(WarehouseService.class);
        UUID jobCardId = UUID.randomUUID();
        UUID movementId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID reelId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        Instant occurredAt = Instant.parse("2026-12-25T06:00:00Z");
        when(warehouse.listMaterialIssues(jobCardId)).thenReturn(List.of(
                new WarehouseService.MovementView(movementId, itemId, "KRAFT-01", "ISSUE",
                        new BigDecimal("125.000"), reelId, locationId, null, "PRODUCTION_JOB_CARD",
                        jobCardId, "Job Card issue", occurredAt)));

        var result = new ProductionWarehouseMaterialIssueAdapter(warehouse).listMaterialIssues(jobCardId);

        assertEquals(1, result.size());
        assertEquals(movementId, result.getFirst().movementId());
        assertEquals("KRAFT-01", result.getFirst().itemCode());
        assertEquals("ISSUE", result.getFirst().movementType());
        assertEquals(new BigDecimal("125.000"), result.getFirst().quantity());
        assertEquals(reelId, result.getFirst().reelId());
        assertEquals(jobCardId, result.getFirst().sourceRecordId());
    }
}
