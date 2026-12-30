package com.factoryerp.quality.finishedbox;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class QualityCustomerReturnInspectionServiceTest {
    @Mock JdbcTemplate jdbc;
    @Mock AuditService audit;
    @Mock WarehouseCustomerReturnPort warehouse;

    @Test
    void blankReturnedBoxFindingsAreRejectedBeforeAnyDecisionOrWarehouseMutation() {
        QualityCustomerReturnInspectionService service =
                new QualityCustomerReturnInspectionService(jdbc, audit, warehouse);
        var submission = new QualityCustomerReturnInspectionSubmission(
                "quality-return-test-1", UUID.randomUUID(),
                CustomerReturnQualityDisposition.APPROVED, "   ");

        assertThrows(IllegalArgumentException.class, () -> service.record(submission, UUID.randomUUID()));
        verifyNoInteractions(jdbc, audit, warehouse);
    }

    @Test
    void missingInspectorIsRejectedBeforeAnyDecisionOrWarehouseMutation() {
        QualityCustomerReturnInspectionService service =
                new QualityCustomerReturnInspectionService(jdbc, audit, warehouse);
        var submission = new QualityCustomerReturnInspectionSubmission(
                "quality-return-test-2", UUID.randomUUID(),
                CustomerReturnQualityDisposition.HELD, "Inspection findings recorded.");

        assertThrows(IllegalArgumentException.class, () -> service.record(submission, null));
        verifyNoInteractions(jdbc, audit, warehouse);
    }
}
