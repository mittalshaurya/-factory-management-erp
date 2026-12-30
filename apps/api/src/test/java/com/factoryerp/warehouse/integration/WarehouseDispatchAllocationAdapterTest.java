package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.dispatch.DispatchWarehouseAllocationRecorder;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.warehouse.repository.WarehouseStockMovementRepository;
import com.factoryerp.warehouse.repository.WarehouseStockReservationRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.*;

class WarehouseDispatchAllocationAdapterTest {
    @Test
    void rejectsRawMaterialFromFinishedBoxDispatchAllocation() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        ItemRepository items = mock(ItemRepository.class);
        StorageLocationRepository locations = mock(StorageLocationRepository.class);
        WarehouseStockMovementRepository movements = mock(WarehouseStockMovementRepository.class);
        WarehouseStockReservationRepository reservations = mock(WarehouseStockReservationRepository.class);
        DispatchWarehouseAllocationRecorder dispatch = mock(DispatchWarehouseAllocationRecorder.class);
        UserAccountRepository accounts = mock(UserAccountRepository.class);
        AuditService audit = mock(AuditService.class);
        UUID dispatchId = UUID.randomUUID();
        UUID batchId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        Item item = mock(Item.class);

        when(dispatch.findShipmentForUpdate(dispatchId)).thenReturn(Optional.of(
                new DispatchWarehouseAllocationRecorder.DispatchShipmentReference(
                        dispatchId, "DSP-TEST", "ASSIGNED", "SO-TEST", "CUST-TEST",
                        "BOX-TEST", BigDecimal.ONE, null)));
        when(items.findByIdForUpdate(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(ItemType.RAW_MATERIAL);

        var adapter = new WarehouseDispatchAllocationAdapter(jdbc, items, locations, movements,
                reservations, dispatch, accounts, audit);

        assertThrows(ConflictException.class,
                () -> adapter.allocate(dispatchId, batchId, itemId, locationId, actorId));
        verifyNoInteractions(locations, movements, reservations, jdbc, accounts, audit);
    }

    @Test
    void rejectsFinishedGoodWhoseBaseUnitIsNotBox() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        ItemRepository items = mock(ItemRepository.class);
        StorageLocationRepository locations = mock(StorageLocationRepository.class);
        WarehouseStockMovementRepository movements = mock(WarehouseStockMovementRepository.class);
        WarehouseStockReservationRepository reservations = mock(WarehouseStockReservationRepository.class);
        DispatchWarehouseAllocationRecorder dispatch = mock(DispatchWarehouseAllocationRecorder.class);
        UserAccountRepository accounts = mock(UserAccountRepository.class);
        AuditService audit = mock(AuditService.class);
        UUID dispatchId = UUID.randomUUID();
        UUID batchId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        Item item = mock(Item.class);
        UnitOfMeasure unit = mock(UnitOfMeasure.class);

        when(dispatch.findShipmentForUpdate(dispatchId)).thenReturn(Optional.of(
                new DispatchWarehouseAllocationRecorder.DispatchShipmentReference(
                        dispatchId, "DSP-TEST", "ASSIGNED", "SO-TEST", "CUST-TEST",
                        "BOX-TEST", BigDecimal.ONE, null)));
        when(items.findByIdForUpdate(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(ItemType.FINISHED_GOOD);
        when(item.getBaseUnit()).thenReturn(unit);
        when(unit.getCode()).thenReturn("PCS");

        var adapter = new WarehouseDispatchAllocationAdapter(jdbc, items, locations, movements,
                reservations, dispatch, accounts, audit);

        assertThrows(ConflictException.class,
                () -> adapter.allocate(dispatchId, batchId, itemId, locationId, actorId));
        verifyNoInteractions(locations, movements, reservations, jdbc, accounts, audit);
    }

    @Test
    void rejectsUnclassifiedLegacyItemFromDispatchAllocation() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        ItemRepository items = mock(ItemRepository.class);
        StorageLocationRepository locations = mock(StorageLocationRepository.class);
        WarehouseStockMovementRepository movements = mock(WarehouseStockMovementRepository.class);
        WarehouseStockReservationRepository reservations = mock(WarehouseStockReservationRepository.class);
        DispatchWarehouseAllocationRecorder dispatch = mock(DispatchWarehouseAllocationRecorder.class);
        UserAccountRepository accounts = mock(UserAccountRepository.class);
        AuditService audit = mock(AuditService.class);
        UUID dispatchId = UUID.randomUUID();
        UUID batchId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        Item item = mock(Item.class);

        when(dispatch.findShipmentForUpdate(dispatchId)).thenReturn(Optional.of(
                new DispatchWarehouseAllocationRecorder.DispatchShipmentReference(
                        dispatchId, "DSP-TEST", "ASSIGNED", "SO-TEST", "CUST-TEST",
                        "BOX-TEST", BigDecimal.ONE, null)));
        when(items.findByIdForUpdate(itemId)).thenReturn(Optional.of(item));
        when(item.isActive()).thenReturn(true);
        when(item.getItemType()).thenReturn(null);

        var adapter = new WarehouseDispatchAllocationAdapter(jdbc, items, locations, movements,
                reservations, dispatch, accounts, audit);

        assertThrows(ConflictException.class,
                () -> adapter.allocate(dispatchId, batchId, itemId, locationId, actorId));
        verifyNoInteractions(locations, movements, reservations, jdbc, accounts, audit);
    }
}
