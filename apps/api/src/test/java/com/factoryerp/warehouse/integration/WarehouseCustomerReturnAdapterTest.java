package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.sales.SalesCustomerReturnLookup;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;

import java.sql.ResultSet;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class WarehouseCustomerReturnAdapterTest {
    @Mock JdbcTemplate jdbc;
    @Mock AuditService audit;
    @Mock SalesCustomerReturnLookup salesReturns;

    @Test
    void duplicateQrCodesAreRejectedBeforeReadingSalesOrWarehouseRecords() {
        WarehouseCustomerReturnAdapter adapter =
                new WarehouseCustomerReturnAdapter(jdbc, audit, salesReturns);
        UUID returnId = UUID.randomUUID();
        UUID shipmentId = UUID.randomUUID();

        assertThrows(IllegalArgumentException.class, () -> adapter.receive(
                returnId, shipmentId, List.of("BOX-1", " BOX-1 "), UUID.randomUUID()));

        verifyNoInteractions(jdbc, audit, salesReturns);
    }

    @Test
    void returnedBoxIsNotAddedToStockWhenQualityHoldsIt() throws Exception {
        UUID receiptId = UUID.randomUUID();
        UUID returnId = UUID.randomUUID();
        UUID originalBoxId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID inspectorId = UUID.randomUUID();
        UUID decisionId = UUID.randomUUID();
        stubReceipt(receiptId, returnId, originalBoxId, itemId, locationId, "PENDING_QUALITY");

        WarehouseCustomerReturnAdapter adapter =
                new WarehouseCustomerReturnAdapter(jdbc, audit, salesReturns);
        adapter.recordQualityDisposition(receiptId, decisionId,
                CustomerReturnQualityDisposition.HELD, inspectorId);

        verify(jdbc, never()).update(contains("INSERT INTO warehouse_stock_movements"), any(Object[].class));
        verify(jdbc, never()).update(contains("INSERT INTO warehouse_finished_box_batches"), any(Object[].class));
        verify(jdbc, never()).update(contains("INSERT INTO warehouse_finished_boxes"), any(Object[].class));
        verify(jdbc).update(contains("UPDATE warehouse_customer_return_receipts"), any(Object[].class));
    }

    @Test
    void approvedReturnPostsReturnInAndCreatesNewQrInsteadOfReactivatingOriginal() throws Exception {
        UUID receiptId = UUID.randomUUID();
        UUID returnId = UUID.randomUUID();
        UUID originalBoxId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID inspectorId = UUID.randomUUID();
        UUID decisionId = UUID.randomUUID();
        stubReceipt(receiptId, returnId, originalBoxId, itemId, locationId, "PENDING_QUALITY");
        doAnswer(invocation -> {
            RowMapper<?> mapper = invocation.getArgument(1);
            ResultSet rs = mock(ResultSet.class);
            when(rs.getString("production_job_card_reference")).thenReturn("JOB-ORIGINAL-1");
            return List.of(mapper.mapRow(rs, 0));
        }).when(jdbc).query(contains("SELECT ba.production_job_card_reference"),
                any(RowMapper.class), any(Object[].class));

        WarehouseCustomerReturnAdapter adapter =
                new WarehouseCustomerReturnAdapter(jdbc, audit, salesReturns);
        adapter.recordQualityDisposition(receiptId, decisionId,
                CustomerReturnQualityDisposition.APPROVED, inspectorId);

        verify(jdbc).update(contains("'RETURN_IN'"), any(Object[].class));
        verify(jdbc).update(contains("INSERT INTO warehouse_finished_box_batches"), any(Object[].class));
        verify(jdbc).update(contains("INSERT INTO warehouse_finished_boxes"), any(Object[].class));
        verify(jdbc).update(contains("returned_finished_box_id = ?"), any(Object[].class));
        verify(jdbc, never()).update(contains("UPDATE warehouse_finished_boxes"), any(Object[].class));
        verify(audit).record(eq(inspectorId), eq("WAREHOUSE_CUSTOMER_RETURN_QUALITY_DISPOSITION_RECORDED"),
                eq("WAREHOUSE_CUSTOMER_RETURN_RECEIPT"), eq(receiptId), isNull(), anyMap(), anyMap());
    }

    @SuppressWarnings("unchecked")
    private void stubReceipt(UUID receiptId, UUID returnId, UUID originalBoxId,
            UUID itemId, UUID locationId, String status) throws Exception {
        doAnswer(invocation -> {
            RowMapper<Object> mapper = (RowMapper<Object>) invocation.getArgument(1);
            ResultSet rs = mock(ResultSet.class);
            when(rs.getObject("id", UUID.class)).thenReturn(receiptId);
            when(rs.getObject("sales_customer_return_id", UUID.class)).thenReturn(returnId);
            when(rs.getObject("original_finished_box_id", UUID.class)).thenReturn(originalBoxId);
            when(rs.getString("original_box_code")).thenReturn("BOX-ORIGINAL-1");
            when(rs.getObject("item_id", UUID.class)).thenReturn(itemId);
            when(rs.getObject("location_id", UUID.class)).thenReturn(locationId);
            when(rs.getString("receipt_status")).thenReturn(status);
            when(rs.getObject("quality_decision_reference", UUID.class)).thenReturn(null);
            when(rs.getObject("stock_movement_id", UUID.class)).thenReturn(null);
            return List.of(mapper.mapRow(rs, 0));
        }).when(jdbc).query(contains("FROM warehouse_customer_return_receipts"),
                any(RowMapper.class), any(Object[].class));
    }
}
