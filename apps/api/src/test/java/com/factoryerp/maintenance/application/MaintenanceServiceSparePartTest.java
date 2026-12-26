package com.factoryerp.maintenance.application;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.integration.warehouse.WarehouseMaintenanceSparePartPort;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRecord;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.security.UserAccountRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MaintenanceServiceSparePartTest {
    @Mock MaintenanceBreakdownRepository breakdowns;
    @Mock EmployeeRepository employees;
    @Mock UserAccountRepository accounts;
    @Mock AuditService audit;
    @Mock WarehouseMaintenanceSparePartPort warehouse;
    @Mock JdbcTemplate jdbc;
    @Mock MachineRegistryLookup machineRegistry;
    @Mock MaintenanceBreakdownRecord breakdown;
    @Mock Employee technician;
    @Mock ErpPrincipal actor;

    @Test
    void assignedTechnicianCanIssueAcceptedSparePartDuringRepair() {
        UUID breakdownId = UUID.randomUUID();
        UUID employeeId = UUID.randomUUID();
        UUID accountId = UUID.randomUUID();
        UUID reelId = UUID.randomUUID();
        UUID locationId = UUID.randomUUID();
        UUID itemId = UUID.randomUUID();
        UUID movementId = UUID.randomUUID();
        var movement = new WarehouseMaintenanceSparePartPort.MovementSnapshot(
                movementId, itemId, "BEARING-01", "ISSUE", new BigDecimal("2.000"),
                reelId, locationId, "MAINTENANCE_BREAKDOWN", breakdownId,
                "Bearing replaced", Instant.parse("2026-12-25T08:00:00Z"));
        when(breakdowns.findByIdForUpdate(breakdownId)).thenReturn(Optional.of(breakdown));
        when(breakdown.getStatus()).thenReturn(BreakdownStatus.IN_PROGRESS);
        when(breakdown.getAssignedTechnician()).thenReturn(technician);
        when(technician.getId()).thenReturn(employeeId);
        when(actor.getEmployeeId()).thenReturn(employeeId);
        when(actor.getAccountId()).thenReturn(accountId);
        when(warehouse.issueSparePart(any())).thenReturn(movement);

        var service = new MaintenanceService(breakdowns, employees, accounts, audit, warehouse, jdbc, machineRegistry);
        var result = service.recordSparePartUsage(breakdownId, reelId, locationId,
                new BigDecimal("2.000"), "maint-spare-part-1", "Bearing replaced",
                null, actor);

        assertEquals(movementId, result.movementId());
        verify(warehouse).issueSparePart(argThat(command ->
                breakdownId.equals(command.breakdownId())
                        && reelId.equals(command.reelId())
                        && locationId.equals(command.locationId())
                        && accountId.equals(command.actorAccountId())
                        && new BigDecimal("2.000").compareTo(command.quantity()) == 0));
        verify(audit).record(eq(accountId), eq("MAINTENANCE_SPARE_PART_USAGE_RECORDED"),
                eq("MAINTENANCE_BREAKDOWN"), eq(breakdownId), eq("Bearing replaced"),
                isNull(), any());
    }

    @Test
    void onlyAssignedTechnicianCanIssueSpareParts() {
        UUID breakdownId = UUID.randomUUID();
        when(breakdowns.findByIdForUpdate(breakdownId)).thenReturn(Optional.of(breakdown));
        when(breakdown.getStatus()).thenReturn(BreakdownStatus.IN_PROGRESS);
        when(breakdown.getAssignedTechnician()).thenReturn(technician);
        when(technician.getId()).thenReturn(UUID.randomUUID());
        when(actor.getEmployeeId()).thenReturn(UUID.randomUUID());

        var service = new MaintenanceService(breakdowns, employees, accounts, audit, warehouse, jdbc, machineRegistry);

        assertThrows(ConflictException.class, () -> service.recordSparePartUsage(
                breakdownId, UUID.randomUUID(), UUID.randomUUID(), BigDecimal.ONE,
                "maint-spare-part-2", "Part replacement", null, actor));
        verifyNoInteractions(warehouse);
    }

    @Test
    void sparePartsCannotBeIssuedAfterBreakdownIsClosed() {
        UUID breakdownId = UUID.randomUUID();
        when(breakdowns.findByIdForUpdate(breakdownId)).thenReturn(Optional.of(breakdown));
        when(breakdown.getStatus()).thenReturn(BreakdownStatus.CLOSED);

        var service = new MaintenanceService(breakdowns, employees, accounts, audit, warehouse, jdbc, machineRegistry);

        assertThrows(ConflictException.class, () -> service.recordSparePartUsage(
                breakdownId, UUID.randomUUID(), UUID.randomUUID(), BigDecimal.ONE,
                "maint-spare-part-3", "Part replacement", null, actor));
        verifyNoInteractions(warehouse);
    }
}
