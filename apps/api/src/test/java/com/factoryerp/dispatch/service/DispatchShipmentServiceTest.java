package com.factoryerp.dispatch.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.dispatch.persistence.DispatchShipment;
import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.integration.quality.QualityPdiDispatchLookup;
import com.factoryerp.integration.sales.SalesDispatchRequestPort;
import com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class DispatchShipmentServiceTest {
    @Test
    void adminQuantityChangeReleasesAndReallocatesWarehouseBoxesAtomically() {
        DispatchShipmentRepository shipments = mock(DispatchShipmentRepository.class);
        UserAccountRepository accounts = mock(UserAccountRepository.class);
        AuditService audit = mock(AuditService.class);
        WarehouseDispatchAllocationPort warehouse = mock(WarehouseDispatchAllocationPort.class);
        QualityPdiDispatchLookup quality = mock(QualityPdiDispatchLookup.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        SalesDispatchRequestPort sales = mock(SalesDispatchRequestPort.class);
        DispatchShipmentService service = new DispatchShipmentService(
                shipments, accounts, audit, warehouse, quality, jdbc, sales);

        UUID shipmentId = UUID.randomUUID(), actorId = UUID.randomUUID();
        UUID batchId = UUID.randomUUID(), itemId = UUID.randomUUID(), locationId = UUID.randomUUID();
        UserAccount actor = mock(UserAccount.class);
        DispatchShipment shipment = new DispatchShipment("DSP-TEST-01", "SDR-01", "SO-01",
                "Customer", "Product", new BigDecimal("100"), new BigDecimal("50"), actor);
        shipment.recordWarehouseAllocation("old-allocation", new BigDecimal("50"), actor);

        when(shipments.findById(shipmentId)).thenReturn(Optional.of(shipment));
        when(shipments.findByIdForUpdate(shipmentId)).thenReturn(Optional.of(shipment));
        when(shipments.save(any(DispatchShipment.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(accounts.getReferenceById(actorId)).thenReturn(actor);
        UUID requestId = UUID.randomUUID(), salesOrderId = UUID.randomUUID();
        when(sales.lockRequestByReferenceForDispatchMutation("SDR-01")).thenReturn(Optional.of(
                new SalesDispatchRequestPort.DispatchRequestSnapshot(requestId, "SDR-01", salesOrderId,
                        "SO-01", "Customer", "Customer", "Product", null, new BigDecimal("100"),
                        new BigDecimal("50"), "BOX", "DISPATCH_CREATED", shipmentId, "DSP-TEST-01")));
        when(warehouse.getAllocation(shipmentId, "old-allocation")).thenReturn(
                new WarehouseDispatchAllocationPort.AllocationSnapshot("old-allocation", shipmentId,
                        batchId, itemId, locationId, new BigDecimal("50"), "ACTIVE"));
        when(warehouse.releaseAllocation(shipmentId, "old-allocation", actorId)).thenReturn(
                new WarehouseDispatchAllocationPort.ReleaseSnapshot("WH-REL-old-allocation", 50));
        when(warehouse.allocate(shipmentId, batchId, itemId, locationId, actorId)).thenAnswer(invocation -> {
            shipment.replaceWarehouseAllocation("old-allocation", "new-allocation",
                    new BigDecimal("40"), actor);
            return new WarehouseDispatchAllocationPort.AllocationSnapshot("new-allocation", shipmentId,
                    batchId, itemId, locationId, new BigDecimal("40"), "ACTIVE");
        });

        DispatchShipmentService.ShipmentView result = service.approveAllocatedQuantityChange(
                shipmentId, new BigDecimal("40"), "Customer revised shipment quantity", actorId, "ADMIN");

        assertEquals(new BigDecimal("40"), result.plannedShipmentQuantity());
        assertEquals(new BigDecimal("40"), result.warehouseAllocatedQuantity());
        assertEquals("new-allocation", result.warehouseAllocationReference());
        assertEquals("ADMIN", shipment.getQuantityApproval().get("authority"));
        assertEquals("40", shipment.getQuantityApproval().get("approvedQuantity"));
        assertEquals("DSP-TEST-01", shipment.getQuantityApproval().get("scopeReference"));
        verify(warehouse).releaseAllocation(shipmentId, "old-allocation", actorId);
        verify(warehouse).allocate(shipmentId, batchId, itemId, locationId, actorId);
        verify(sales).recordDispatchQuantityAmended(any(), eq(shipmentId), eq(new BigDecimal("50")),
                eq(new BigDecimal("40")), eq("Customer revised shipment quantity"), eq(actorId));
        verify(audit).record(eq(actorId), eq("DISPATCH_POST_ALLOCATION_QUANTITY_APPROVED"),
                eq("DISPATCH_SHIPMENT"), eq(shipmentId), eq("Customer revised shipment quantity"), anyMap(), anyMap());
    }

    @Test
    void quantityChangeRequiresAdminApproval() {
        DispatchShipmentService service = new DispatchShipmentService(
                mock(DispatchShipmentRepository.class), mock(UserAccountRepository.class),
                mock(AuditService.class), mock(WarehouseDispatchAllocationPort.class),
                mock(QualityPdiDispatchLookup.class), mock(JdbcTemplate.class),
                mock(SalesDispatchRequestPort.class));

        assertThrows(org.springframework.security.access.AccessDeniedException.class,
                () -> service.approveAllocatedQuantityChange(UUID.randomUUID(),
                        new BigDecimal("40"), "reason", UUID.randomUUID(), "DISPATCH"));
    }

    @Test
    void incompleteWarehouseReleasePreventsQuantityChangeAndReallocation() {
        DispatchShipmentRepository shipments = mock(DispatchShipmentRepository.class);
        UserAccountRepository accounts = mock(UserAccountRepository.class);
        WarehouseDispatchAllocationPort warehouse = mock(WarehouseDispatchAllocationPort.class);
        UUID shipmentId = UUID.randomUUID(), actorId = UUID.randomUUID();
        UUID batchId = UUID.randomUUID(), itemId = UUID.randomUUID(), locationId = UUID.randomUUID();
        UserAccount actor = mock(UserAccount.class);
        DispatchShipment shipment = new DispatchShipment("DSP-TEST-02", "SDR-02", "SO-02",
                "Customer", "Product", new BigDecimal("100"), new BigDecimal("50"), actor);
        shipment.recordWarehouseAllocation("old-allocation", new BigDecimal("50"), actor);
        when(shipments.findById(shipmentId)).thenReturn(Optional.of(shipment));
        when(shipments.findByIdForUpdate(shipmentId)).thenReturn(Optional.of(shipment));
        when(accounts.getReferenceById(actorId)).thenReturn(actor);
        SalesDispatchRequestPort sales = mock(SalesDispatchRequestPort.class);
        when(sales.lockRequestByReferenceForDispatchMutation("SDR-02")).thenReturn(Optional.of(
                new SalesDispatchRequestPort.DispatchRequestSnapshot(UUID.randomUUID(), "SDR-02", UUID.randomUUID(),
                        "SO-02", "Customer", "Customer", "Product", null, new BigDecimal("100"),
                        new BigDecimal("50"), "BOX", "DISPATCH_CREATED", shipmentId, "DSP-TEST-02")));
        when(warehouse.getAllocation(shipmentId, "old-allocation")).thenReturn(
                new WarehouseDispatchAllocationPort.AllocationSnapshot("old-allocation", shipmentId,
                        batchId, itemId, locationId, new BigDecimal("50"), "ACTIVE"));
        when(warehouse.releaseAllocation(shipmentId, "old-allocation", actorId)).thenReturn(
                new WarehouseDispatchAllocationPort.ReleaseSnapshot("WH-REL-old-allocation", 49));

        DispatchShipmentService service = new DispatchShipmentService(
                shipments, accounts, mock(AuditService.class), warehouse,
                mock(QualityPdiDispatchLookup.class), mock(JdbcTemplate.class),
                sales);

        assertThrows(ConflictException.class, () -> service.approveAllocatedQuantityChange(
                shipmentId, new BigDecimal("40"), "reason", actorId, "ADMIN"));
        assertEquals(new BigDecimal("50"), shipment.getPlannedShipmentQuantity());
        verify(warehouse, never()).allocate(any(), any(), any(), any(), any());
    }
}
