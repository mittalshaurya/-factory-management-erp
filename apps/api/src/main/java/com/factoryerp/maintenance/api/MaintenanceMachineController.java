package com.factoryerp.maintenance.api;

import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.application.MaintenanceMachineRegistryService;
import com.factoryerp.maintenance.domain.PreventiveInspectionResult;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/maintenance")
public class MaintenanceMachineController {
    private final MaintenanceMachineRegistryService service;

    public MaintenanceMachineController(MaintenanceMachineRegistryService service) {
        this.service = service;
    }

    @GetMapping("/machines")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<MachineRegistryLookup.MachineSnapshot> listMachines() {
        return service.listMachines();
    }

    @GetMapping("/machines/qr/{payload}")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public MaintenanceMachineRegistryService.MachineRecordView resolveMachineQr(@PathVariable String payload) {
        return service.resolveQr(payload);
    }

    @GetMapping("/machines/{machineId}")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public MaintenanceMachineRegistryService.MachineRecordView getMachine(@PathVariable UUID machineId) {
        return service.getMachine(machineId);
    }

    @GetMapping("/machines/{machineId}/schedules")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<MaintenanceMachineRegistryService.ScheduleView> listSchedules(@PathVariable UUID machineId) {
        return service.listSchedules(machineId);
    }

    @PostMapping("/machines/{machineId}/schedules")
    @PreAuthorize("hasAuthority('maintenance:schedule:manage')")
    public ResponseEntity<MaintenanceMachineRegistryService.ScheduleView> createSchedule(
            @PathVariable UUID machineId, @Valid @RequestBody ScheduleInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createSchedule(
                machineId, request.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/schedules/{scheduleId}")
    @PreAuthorize("hasAuthority('maintenance:schedule:manage')")
    public MaintenanceMachineRegistryService.ScheduleView updateSchedule(
            @PathVariable UUID scheduleId, @Valid @RequestBody ScheduleInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.updateSchedule(scheduleId, request.toRequest(), actor.getAccountId());
    }

    @PostMapping("/schedules/{scheduleId}/inspections")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public ResponseEntity<MaintenanceMachineRegistryService.InspectionView> recordInspection(
            @PathVariable UUID scheduleId, @Valid @RequestBody InspectionInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.recordInspection(
                scheduleId, request.toRequest(), actor.getAccountId()));
    }

    public record ScheduleInput(
            @NotBlank @Size(max = 180) String title,
            @Size(max = 20000) String instructions,
            @NotNull @Min(1) @Max(3650) Integer intervalDays,
            @NotNull LocalDate nextDueDate,
            Boolean active) {
        MaintenanceMachineRegistryService.ScheduleRequest toRequest() {
            return new MaintenanceMachineRegistryService.ScheduleRequest(
                    title, instructions, intervalDays, nextDueDate, active);
        }
    }

    public record InspectionInput(
            @NotNull PreventiveInspectionResult result,
            @Size(max = 4000) String notes) {
        MaintenanceMachineRegistryService.InspectionRequest toRequest() {
            return new MaintenanceMachineRegistryService.InspectionRequest(result, notes);
        }
    }
}
