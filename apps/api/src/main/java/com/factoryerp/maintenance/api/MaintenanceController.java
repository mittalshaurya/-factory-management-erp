package com.factoryerp.maintenance.api;

import com.factoryerp.maintenance.application.MaintenanceService;
import com.factoryerp.maintenance.application.MaintenanceMachineRegistryService;
import com.factoryerp.maintenance.domain.PreventiveInspectionResult;
import com.factoryerp.maintenance.application.MaintenanceService.BreakdownView;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.integration.warehouse.WarehouseMaintenanceSparePartPort;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;
import java.time.LocalDate;
import java.math.BigDecimal;

@RestController
@RequestMapping("/api/maintenance/breakdowns")
public class MaintenanceController {
    private final MaintenanceService service;
    private final MaintenanceMachineRegistryService machineRegistry;
    public MaintenanceController(MaintenanceService service, MaintenanceMachineRegistryService machineRegistry) {
        this.service = service;
        this.machineRegistry = machineRegistry;
    }

    @GetMapping("/machines")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<com.factoryerp.integration.masterdata.MachineRegistryLookup.MachineSnapshot> listMachines() {
        return machineRegistry.listMachines();
    }

    @GetMapping("/machines/qr/{payload}")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public MaintenanceMachineRegistryService.MachineRecordView resolveMachineQr(@PathVariable String payload) {
        return machineRegistry.resolveQr(payload);
    }

    @GetMapping("/machines/{machineId}")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public MaintenanceMachineRegistryService.MachineRecordView getMachine(@PathVariable UUID machineId) {
        return machineRegistry.getMachine(machineId);
    }

    @GetMapping("/machines/{machineId}/schedules")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<MaintenanceMachineRegistryService.ScheduleView> listSchedules(@PathVariable UUID machineId) {
        return machineRegistry.listSchedules(machineId);
    }

    @PostMapping("/machines/{machineId}/schedules")
    @PreAuthorize("hasAuthority('maintenance:schedule:manage')")
    public ResponseEntity<MaintenanceMachineRegistryService.ScheduleView> createSchedule(
            @PathVariable UUID machineId, @Valid @RequestBody ScheduleInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(machineRegistry.createSchedule(
                machineId, request.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/schedules/{scheduleId}")
    @PreAuthorize("hasAuthority('maintenance:schedule:manage')")
    public MaintenanceMachineRegistryService.ScheduleView updateSchedule(
            @PathVariable UUID scheduleId, @Valid @RequestBody ScheduleInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return machineRegistry.updateSchedule(scheduleId, request.toRequest(), actor.getAccountId());
    }

    @PostMapping("/schedules/{scheduleId}/inspections")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public ResponseEntity<MaintenanceMachineRegistryService.InspectionView> recordInspection(
            @PathVariable UUID scheduleId, @Valid @RequestBody InspectionInput request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(machineRegistry.recordInspection(
                scheduleId, request.toRequest(), actor.getAccountId()));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('maintenance:report')")
    public BreakdownView report(@Valid @RequestBody ReportBreakdownRequest request,
                                @AuthenticationPrincipal ErpPrincipal actor) {
        return service.report(request.machineId(), request.machineReference(), request.problemDescription(), actor);
    }

    @GetMapping
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<BreakdownView> list(@RequestParam(required = false) BreakdownStatus status,
                                    @RequestParam(required = false) String machineReference) {
        return service.list(status, machineReference);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public BreakdownView get(@PathVariable UUID id) { return service.get(id); }

    @PostMapping("/{id}/assignment")
    @PreAuthorize("hasAuthority('maintenance:assign')")
    public BreakdownView assign(@PathVariable UUID id, @Valid @RequestBody AssignTechnicianRequest request,
                                @AuthenticationPrincipal ErpPrincipal actor) {
        return service.assign(id, request.technicianEmployeeId(), actor);
    }

    @PostMapping("/{id}/repair-start")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public BreakdownView startRepair(@PathVariable UUID id, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.startRepair(id, actor);
    }

    @PostMapping("/{id}/machine-test")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public BreakdownView machineTest(@PathVariable UUID id, @Valid @RequestBody MachineTestRequest request,
                                     @AuthenticationPrincipal ErpPrincipal actor) {
        return service.recordMachineTest(id, request.operational(), request.note(), actor);
    }

    @GetMapping("/spare-parts/available")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public List<WarehouseMaintenanceSparePartPort.ReelAvailability> listAvailableSpareParts() {
        return service.listAvailableSpareParts();
    }

    @GetMapping("/{id}/spare-parts")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<WarehouseMaintenanceSparePartPort.MovementSnapshot> listSparePartUsage(@PathVariable UUID id) {
        return service.listSparePartUsage(id);
    }

    @PostMapping("/{id}/spare-parts")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public ResponseEntity<WarehouseMaintenanceSparePartPort.MovementSnapshot> recordSparePartUsage(
            @PathVariable UUID id, @Valid @RequestBody SparePartUsageRequest request,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.recordSparePartUsage(
                id, request.reelId(), request.locationId(), request.quantity(),
                request.idempotencyKey(), request.reason(), request.fifoOverrideReason(), actor));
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

    public record ReportBreakdownRequest(
            UUID machineId,
            @Size(max = 120) String machineReference,
            @NotBlank @Size(max = 2000) String problemDescription) {}
    public record AssignTechnicianRequest(@NotNull UUID technicianEmployeeId) {}
    public record MachineTestRequest(@NotNull Boolean operational, @Size(max = 2000) String note) {}
    public record SparePartUsageRequest(
            @NotNull UUID reelId,
            @NotNull UUID locationId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantity,
            @NotBlank @Size(max = 160) String idempotencyKey,
            @NotBlank @Size(max = 500) String reason,
            @Size(max = 500) String fifoOverrideReason) {}

}
