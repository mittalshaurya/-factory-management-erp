package com.factoryerp.warehouse.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.production.ProductionFinishedBoxOutputLookup;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class WarehouseFinishedBoxServiceTest {
    @Mock JdbcTemplate jdbc;
    @Mock ItemRepository items;
    @Mock StorageLocationRepository locations;
    @Mock UserAccountRepository accounts;
    @Mock AuditService audit;
    @Mock ProductionFinishedBoxOutputLookup productionOutputs;

    @Test
    void receivesBatchAndCreatesUniquePendingBoxIdentifiersWithoutPostingStock() {
        UUID actorId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UserAccount actor = mock(UserAccount.class);
        Item item = mock(Item.class);
        StorageLocation location = mock(StorageLocation.class);
        UnitOfMeasure unit = mock(UnitOfMeasure.class);
        when(items.findById(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(ItemType.FINISHED_GOOD);
        when(item.getId()).thenReturn(itemId);
        when(item.getCode()).thenReturn("FG-BOX");
        when(item.getName()).thenReturn("Finished carton");
        when(item.getBaseUnit()).thenReturn(unit);
        when(unit.getCode()).thenReturn("BOX");
        when(locations.findById(locationId)).thenReturn(Optional.of(location));
        when(location.isActive()).thenReturn(true);
        when(location.getId()).thenReturn(locationId);
        when(location.getCode()).thenReturn("FG-A1");
        when(accounts.findById(actorId)).thenReturn(Optional.of(actor));
        when(actor.getId()).thenReturn(actorId);
        when(jdbc.queryForObject(anyString(), eq(Long.class), any(Object[].class))).thenReturn(0L);
        when(productionOutputs.findByJobCardNumberForUpdate("JOB-2026-001")).thenReturn(Optional.of(
                new ProductionFinishedBoxOutputLookup.FinishedBoxOutputSnapshot(
                        UUID.randomUUID(), "JOB-2026-001", "IN_PROGRESS", 25L, itemId)));
        when(jdbc.update(anyString(), any(Object[].class))).thenReturn(1);

        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);
        WarehouseFinishedBoxService.FinishedBoxBatchView result = service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-001", "JOB-2026-001", itemId, locationId, 3), actorId);

        assertEquals("PENDING_QUALITY", result.status());
        assertEquals(3, result.boxCount());
        assertEquals(3, result.pendingQualityCount());
        assertEquals("BOX", result.baseUnitCode());
        assertEquals(3, result.boxes().size());
        assertTrue(result.boxes().stream().allMatch(box -> "PENDING_QUALITY".equals(box.status())));
        assertEquals(3, result.boxes().stream().map(WarehouseFinishedBoxService.FinishedBoxView::boxCode).distinct().count());
        verify(jdbc, times(4)).update(anyString(), any(Object[].class));
        verify(jdbc, never()).update(contains("warehouse_stock_movements"), any(Object[].class));
        verify(productionOutputs).findByJobCardNumberForUpdate("JOB-2026-001");
        verify(jdbc).queryForObject(contains("customer_return_receipt_id IS NOT NULL"),
                eq(Long.class), any(Object[].class));
        verify(audit).record(eq(actorId), eq("WAREHOUSE_FINISHED_BOX_BATCH_RECEIVED"),
                eq("WAREHOUSE_FINISHED_BOX_BATCH"), eq(result.id()), isNull(), isNull(), anyMap());
    }

    @Test
    void rejectsFinishedBoxReceiptThatExceedsRecordedProductionBundles() {
        String jobCardNumber = "JOB-2026-003";
        UUID itemId = UUID.randomUUID();
        when(productionOutputs.findByJobCardNumberForUpdate(jobCardNumber)).thenReturn(Optional.of(
                new ProductionFinishedBoxOutputLookup.FinishedBoxOutputSnapshot(
                        UUID.randomUUID(), jobCardNumber, "IN_PROGRESS", 25L, itemId)));
        when(jdbc.queryForObject(anyString(), eq(Long.class), any(Object[].class))).thenReturn(24L);

        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);

        assertThrows(ConflictException.class, () -> service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-003", jobCardNumber, itemId, UUID.randomUUID(), 2),
                UUID.randomUUID()));
        verifyNoInteractions(items, locations, accounts, audit);
        verify(jdbc, never()).update(anyString(), any(Object[].class));
    }

    @Test
    void rejectsFinishedBoxReceiptAfterProductionJobCardIsCompleted() {
        String jobCardNumber = "JOB-2026-004";
        when(productionOutputs.findByJobCardNumberForUpdate(jobCardNumber)).thenReturn(Optional.of(
                new ProductionFinishedBoxOutputLookup.FinishedBoxOutputSnapshot(
                        UUID.randomUUID(), jobCardNumber, "COMPLETED", 25L, UUID.randomUUID())));

        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);

        assertThrows(ConflictException.class, () -> service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-004", jobCardNumber, UUID.randomUUID(), UUID.randomUUID(), 1),
                UUID.randomUUID()));
        verifyNoInteractions(items, locations, accounts, audit);
        verify(jdbc, never()).update(anyString(), any(Object[].class));
    }


    @Test
    void rejectsInvalidBatchSizeBeforeWritingAnyRecord() {
        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);
        assertThrows(IllegalArgumentException.class, () -> service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-002", "JOB-2026-002", UUID.randomUUID(), UUID.randomUUID(), 0),
                UUID.randomUUID()));
        verifyNoInteractions(jdbc, items, locations, accounts, audit, productionOutputs);
    }
    @Test
    void rejectsItemNotClassifiedAsFinishedGood() {
        UUID itemId = UUID.randomUUID();
        String jobCardNumber = "JOB-2026-004";
        Item item = mock(Item.class);
        when(productionOutputs.findByJobCardNumberForUpdate(jobCardNumber)).thenReturn(Optional.of(
                new ProductionFinishedBoxOutputLookup.FinishedBoxOutputSnapshot(
                        UUID.randomUUID(), jobCardNumber, "IN_PROGRESS", 25L, itemId)));
        when(jdbc.queryForObject(anyString(), eq(Long.class), any(Object[].class))).thenReturn(0L);
        when(items.findById(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(ItemType.RAW_MATERIAL);

        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);

        assertThrows(ConflictException.class, () -> service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-004", jobCardNumber, itemId, UUID.randomUUID(), 1),
                UUID.randomUUID()));
        verifyNoInteractions(locations, accounts, audit);
        verify(jdbc, never()).update(anyString(), any(Object[].class));
    }

    @Test
    void rejectsFinishedGoodWhoseBaseUnitIsNotIndividualBox() {
        UUID actorId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        String jobCardNumber = "JOB-2026-005";
        Item item = mock(Item.class);
        UnitOfMeasure unit = mock(UnitOfMeasure.class);
        when(productionOutputs.findByJobCardNumberForUpdate(jobCardNumber)).thenReturn(Optional.of(
                new ProductionFinishedBoxOutputLookup.FinishedBoxOutputSnapshot(
                        UUID.randomUUID(), jobCardNumber, "IN_PROGRESS", 25L, itemId)));
        when(jdbc.queryForObject(anyString(), eq(Long.class), any(Object[].class))).thenReturn(0L);
        when(items.findById(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(ItemType.FINISHED_GOOD);
        when(item.getBaseUnit()).thenReturn(unit);
        when(unit.getCode()).thenReturn("PCS");

        WarehouseFinishedBoxService service = new WarehouseFinishedBoxService(
                jdbc, items, locations, accounts, audit, productionOutputs);

        assertThrows(ConflictException.class, () -> service.receiveBatch(
                new WarehouseFinishedBoxService.ReceiveBatchRequest(
                        "BATCH-2026-005", jobCardNumber, itemId, UUID.randomUUID(), 1),
                actorId));
        verifyNoInteractions(locations, accounts, audit);
        verify(jdbc, never()).update(anyString(), any(Object[].class));
    }

}
