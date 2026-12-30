package com.factoryerp.warehouse.integration;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;

import java.sql.ResultSet;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class WarehouseFinishedBoxQualityAdapterTest {
    @Mock JdbcTemplate jdbc;
    @Mock AuditService audit;

    @Test
    void approvedBoxPostsOneImmutableInwardMovementAndUpdatesBatch() throws Exception {
        UUID boxId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        UUID decisionId = UUID.randomUUID();
        stubBoxRow(boxId, itemId, locationId, "PENDING_QUALITY", null);

        WarehouseFinishedBoxQualityAdapter adapter = new WarehouseFinishedBoxQualityAdapter(jdbc, audit);
        adapter.recordDisposition(boxId, decisionId, FinishedBoxQualityDisposition.APPROVED, actorId);

        verify(jdbc).update(contains("INSERT INTO warehouse_stock_movements"), any(Object[].class));
        verify(jdbc).update(contains("UPDATE warehouse_finished_boxes"), any(Object[].class));
        verify(jdbc).update(contains("UPDATE warehouse_finished_box_batches"), any(Object[].class));
        verify(audit).record(eq(actorId), eq("WAREHOUSE_FINISHED_BOX_QUALITY_DISPOSITION_RECORDED"),
                eq("WAREHOUSE_FINISHED_BOX"), eq(boxId), isNull(), anyMap(), anyMap());
    }

    @Test
    void heldBoxDoesNotPostStockAndCanRemainPendingForAnotherQualityDecision() throws Exception {
        UUID boxId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        UUID decisionId = UUID.randomUUID();
        stubBoxRow(boxId, itemId, locationId, "PENDING_QUALITY", null);

        WarehouseFinishedBoxQualityAdapter adapter = new WarehouseFinishedBoxQualityAdapter(jdbc, audit);
        adapter.recordDisposition(boxId, decisionId, FinishedBoxQualityDisposition.HELD, actorId);

        verify(jdbc, never()).update(contains("INSERT INTO warehouse_stock_movements"), any(Object[].class));
        verify(jdbc).update(contains("UPDATE warehouse_finished_boxes"), any(Object[].class));
        verify(jdbc).update(contains("UPDATE warehouse_finished_box_batches"), any(Object[].class));
    }

    @SuppressWarnings("unchecked")
    private void stubBoxRow(UUID boxId, UUID itemId, UUID locationId,
                            String status, UUID previousDecision) throws Exception {
        doAnswer(invocation -> {
            RowMapper<Object> mapper = (RowMapper<Object>) invocation.getArgument(1);
            ResultSet rs = mock(ResultSet.class);
            when(rs.getObject("id", UUID.class)).thenReturn(boxId);
            when(rs.getString("box_code")).thenReturn("BOX-TEST-001");
            when(rs.getString("status")).thenReturn(status);
            when(rs.getObject("quality_decision_reference", UUID.class)).thenReturn(previousDecision);
            when(rs.getObject("cancellation_hold_id", UUID.class)).thenReturn(null);
            when(rs.getObject("stock_movement_id", UUID.class)).thenReturn(null);
            when(rs.getObject("item_id", UUID.class)).thenReturn(itemId);
            when(rs.getObject("location_id", UUID.class)).thenReturn(locationId);
            when(rs.getString("batch_reference")).thenReturn("BATCH-TEST-001");
            return List.of(mapper.mapRow(rs, 0));
        }).when(jdbc).query(anyString(), any(RowMapper.class), any(Object[].class));
    }
}
