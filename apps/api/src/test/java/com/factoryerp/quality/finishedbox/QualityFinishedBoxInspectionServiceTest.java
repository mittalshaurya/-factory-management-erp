package com.factoryerp.quality.finishedbox;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import com.factoryerp.integration.quality.WarehouseFinishedBoxQualityPort;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class QualityFinishedBoxInspectionServiceTest {
    @Mock JdbcTemplate jdbc;
    @Mock AuditService audit;
    @Mock WarehouseFinishedBoxQualityPort warehouse;

    @Test
    void blankInspectionFindingsAreRejectedBeforeAnyDecisionOrWarehouseMutation() {
        QualityFinishedBoxInspectionService service =
                new QualityFinishedBoxInspectionService(jdbc, audit, warehouse);
        var submission = new QualityFinishedBoxInspectionSubmission(
                "quality-box-test-1", UUID.randomUUID(),
                FinishedBoxQualityDisposition.APPROVED, "   ");

        assertThrows(IllegalArgumentException.class, () -> service.record(submission, UUID.randomUUID()));
        verifyNoInteractions(jdbc, audit, warehouse);
    }

    @Test
    void missingInspectorIsRejectedBeforeAnyDecisionOrWarehouseMutation() {
        QualityFinishedBoxInspectionService service =
                new QualityFinishedBoxInspectionService(jdbc, audit, warehouse);
        var submission = new QualityFinishedBoxInspectionSubmission(
                "quality-box-test-2", UUID.randomUUID(),
                FinishedBoxQualityDisposition.HELD, "Visual check completed.");

        assertThrows(IllegalArgumentException.class, () -> service.record(submission, null));
        verifyNoInteractions(jdbc, audit, warehouse);
    }
}
