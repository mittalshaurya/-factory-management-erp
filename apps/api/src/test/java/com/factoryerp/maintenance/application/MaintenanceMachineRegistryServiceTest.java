package com.factoryerp.maintenance.application;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.domain.PreventiveInspectionResult;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveInspection;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveInspectionRepository;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveSchedule;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveScheduleRepository;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.ResultSetExtractor;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

class MaintenanceMachineRegistryServiceTest {
    @Test
    void passingInspectionAdvancesNextDueDateByConfiguredInterval() {
        UUID machineId = UUID.randomUUID(), scheduleId = UUID.randomUUID(), actorId = UUID.randomUUID();
        LocalDate dueDate = LocalDate.of(2026, 12, 20);
        MaintenancePreventiveSchedule schedule = new MaintenancePreventiveSchedule(
                machineId, "Hydraulic inspection", "Check pressure and leaks", 30, dueDate, actorId);
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        MaintenancePreventiveScheduleRepository schedules = mock(MaintenancePreventiveScheduleRepository.class);
        MaintenancePreventiveInspectionRepository inspections = mock(MaintenancePreventiveInspectionRepository.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(schedules.findByIdForUpdate(scheduleId)).thenReturn(Optional.of(schedule));
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId, true)));
        when(inspections.saveAndFlush(any(MaintenancePreventiveInspection.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        doReturn(null).when(jdbc).query(anyString(), any(ResultSetExtractor.class), any(Object[].class));

        MaintenanceMachineRegistryService service = new MaintenanceMachineRegistryService(
                machines, mock(MaintenanceBreakdownRepository.class), schedules, inspections,
                mock(AuditService.class), jdbc);
        var result = service.recordInspection(scheduleId,
                new MaintenanceMachineRegistryService.InspectionRequest(PreventiveInspectionResult.PASS, "Pressure normal"),
                actorId);

        assertEquals(PreventiveInspectionResult.PASS, result.result());
        assertEquals(LocalDate.now(ZoneId.of("Asia/Kolkata")).plusDays(30), schedule.getNextDueDate());
        verify(inspections).saveAndFlush(any(MaintenancePreventiveInspection.class));
    }

    @Test
    void failedInspectionRemainsDueAndDoesNotAdvanceSchedule() {
        UUID machineId = UUID.randomUUID(), scheduleId = UUID.randomUUID(), actorId = UUID.randomUUID();
        LocalDate dueDate = LocalDate.of(2026, 12, 20);
        MaintenancePreventiveSchedule schedule = new MaintenancePreventiveSchedule(
                machineId, "Hydraulic inspection", "Check pressure and leaks", 30, dueDate, actorId);
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        MaintenancePreventiveScheduleRepository schedules = mock(MaintenancePreventiveScheduleRepository.class);
        MaintenancePreventiveInspectionRepository inspections = mock(MaintenancePreventiveInspectionRepository.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(schedules.findByIdForUpdate(scheduleId)).thenReturn(Optional.of(schedule));
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId, true)));
        when(inspections.saveAndFlush(any(MaintenancePreventiveInspection.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        doReturn(null).when(jdbc).query(anyString(), any(ResultSetExtractor.class), any(Object[].class));

        MaintenanceMachineRegistryService service = new MaintenanceMachineRegistryService(
                machines, mock(MaintenanceBreakdownRepository.class), schedules, inspections,
                mock(AuditService.class), jdbc);
        var result = service.recordInspection(scheduleId,
                new MaintenanceMachineRegistryService.InspectionRequest(PreventiveInspectionResult.FAIL, "Pressure leak found"),
                actorId);

        assertEquals(PreventiveInspectionResult.FAIL, result.result());
        assertEquals(dueDate, schedule.getNextDueDate());
    }

    @Test
    void inactiveMachineCannotReceivePreventiveInspection() {
        UUID machineId = UUID.randomUUID(), scheduleId = UUID.randomUUID(), actorId = UUID.randomUUID();
        MaintenancePreventiveSchedule schedule = new MaintenancePreventiveSchedule(
                machineId, "Safety inspection", null, 7, LocalDate.of(2026, 12, 26), actorId);
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        MaintenancePreventiveScheduleRepository schedules = mock(MaintenancePreventiveScheduleRepository.class);
        MaintenancePreventiveInspectionRepository inspections = mock(MaintenancePreventiveInspectionRepository.class);
        when(schedules.findByIdForUpdate(scheduleId)).thenReturn(Optional.of(schedule));
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId, false)));

        MaintenanceMachineRegistryService service = new MaintenanceMachineRegistryService(
                machines, mock(MaintenanceBreakdownRepository.class), schedules, inspections,
                mock(AuditService.class), mock(JdbcTemplate.class));

        assertThrows(ConflictException.class, () -> service.recordInspection(scheduleId,
                new MaintenanceMachineRegistryService.InspectionRequest(PreventiveInspectionResult.PASS, null),
                actorId));
        verifyNoInteractions(inspections);
    }

    @Test
    void unresolvedFailedInspectionPreventsScheduleDeactivation() {
        UUID machineId = UUID.randomUUID(), scheduleId = UUID.randomUUID(), actorId = UUID.randomUUID();
        MaintenancePreventiveSchedule schedule = new MaintenancePreventiveSchedule(
                machineId, "Hydraulic inspection", "Check pressure", 30,
                LocalDate.of(2026, 12, 26), actorId);
        MaintenancePreventiveInspection failed = new MaintenancePreventiveInspection(
                scheduleId, machineId, LocalDate.of(2026, 12, 26), actorId,
                Instant.now(), PreventiveInspectionResult.FAIL, "Leak found");
        MaintenancePreventiveScheduleRepository schedules = mock(MaintenancePreventiveScheduleRepository.class);
        MaintenancePreventiveInspectionRepository inspections = mock(MaintenancePreventiveInspectionRepository.class);
        when(schedules.findByIdForUpdate(scheduleId)).thenReturn(Optional.of(schedule));
        when(inspections.findTopByScheduleIdOrderByPerformedAtDescIdDesc(scheduleId)).thenReturn(Optional.of(failed));

        MaintenanceMachineRegistryService service = new MaintenanceMachineRegistryService(
                mock(MachineRegistryLookup.class), mock(MaintenanceBreakdownRepository.class),
                schedules, inspections, mock(AuditService.class), mock(JdbcTemplate.class));

        assertThrows(ConflictException.class, () -> service.updateSchedule(scheduleId,
                new MaintenanceMachineRegistryService.ScheduleRequest(
                        "Hydraulic inspection", "Check pressure", 30,
                        LocalDate.of(2027, 1, 25), false), actorId));
        verify(schedules, never()).saveAndFlush(any(MaintenancePreventiveSchedule.class));
    }


    private MachineRegistryLookup.MachineSnapshot machine(UUID id, boolean active) {
        return new MachineRegistryLookup.MachineSnapshot(id, "MACHINE-01", "Machine 1", "PRODUCTION",
                null, null, null, null, null, "Production hall", active, UUID.randomUUID().toString(),
                Instant.now(), Instant.now());
    }
}
