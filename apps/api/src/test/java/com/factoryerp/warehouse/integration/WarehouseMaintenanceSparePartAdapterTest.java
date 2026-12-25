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

class WarehouseMaintenanceSparePartAdapterTest {
    @Test
    void exposesAvailableReelsAndBreakdownMovementsWithoutGrantingWarehouseWrites() {
        WarehouseService warehouse = mock(WarehouseService.class);
        UUID breakdownId = UUID.randomUUID();
        UUID movementId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID reelId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        Instant occurredAt = Instant.parse("2026-12-25T08:00:00Z");
        when(warehouse.listAvailableMaintenanceSparePartReels()).thenReturn(List.of(
                new WarehouseService.ReelBalanceView(reelId, "REEL-01", itemId, "BEARING-01",
                        "PCS", locationId, "SP-01", new BigDecimal("10"), BigDecimal.ZERO,
                        new BigDecimal("10"))));
        when(warehouse.listMaintenanceSparePartMovements(breakdownId)).thenReturn(List.of(
                new WarehouseService.MovementView(movementId, itemId, "BEARING-01", "ISSUE",
                        new BigDecimal("2"), reelId, locationId, null, "MAINTENANCE_BREAKDOWN",
                        breakdownId, "Bearing replaced", occurredAt)));

        var adapter = new WarehouseMaintenanceSparePartAdapter(warehouse);
        var available = adapter.listAvailableReels();
        var history = adapter.listSparePartMovements(breakdownId);

        assertEquals(1, available.size());
        assertEquals("BEARING-01", available.getFirst().itemCode());
        assertEquals(new BigDecimal("10"), available.getFirst().available());
        assertEquals(1, history.size());
        assertEquals(movementId, history.getFirst().movementId());
        assertEquals("MAINTENANCE_BREAKDOWN", history.getFirst().sourceSystem());
    }
}
