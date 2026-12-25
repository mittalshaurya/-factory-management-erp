package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.quality.ProductionJobCardQualityLookup.CompletionSnapshot;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doReturn;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import org.mockito.ArgumentCaptor;

class QualityProductionJobCardCompletionAdapterTest {
    @Test
    void readsLatestInspectionPerFinishedBoxAndAggregatesEveryDisposition() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        CompletionSnapshot expected = new CompletionSnapshot(8, 5, 1, 1, 1);
        doReturn(expected).when(jdbc).queryForObject(anyString(), any(RowMapper.class), eq("JC-QUALITY"));

        QualityProductionJobCardCompletionAdapter adapter = new QualityProductionJobCardCompletionAdapter(jdbc);
        CompletionSnapshot actual = adapter.findCompletionSnapshot("JC-QUALITY");

        assertEquals(8, actual.totalBoxes());
        assertEquals(5, actual.approvedBoxes());
        assertEquals(1, actual.pendingBoxes());
        assertEquals(1, actual.heldBoxes());
        assertEquals(1, actual.rejectedBoxes());
        assertTrue(!actual.allBoxesApproved());

        ArgumentCaptor<String> sql = ArgumentCaptor.forClass(String.class);
        verify(jdbc).queryForObject(sql.capture(), any(RowMapper.class), eq("JC-QUALITY"));
        assertTrue(sql.getValue().contains("LEFT JOIN LATERAL"));
        assertTrue(sql.getValue().contains("ORDER BY inspection.inspected_at DESC, inspection.id DESC"));
        assertTrue(sql.getValue().contains("WHERE batch.production_job_card_reference = ?"));
        assertTrue(sql.getValue().contains("box.customer_return_receipt_id IS NULL"));
    }
}