package com.factoryerp.maintenance.api;

import com.factoryerp.maintenance.application.MaintenanceService;
import com.factoryerp.maintenance.application.MaintenanceService.BreakdownView;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.integration.warehouse.WarehouseMaintenanceSparePartPort;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;
import java.math.BigDecimal;

@RestController
@RequestMapping("/api/maintenance/breakdowns")
public class MaintenanceController {
    private final MaintenanceService service;
    public MaintenanceController(MaintenanceService service) { this.service = service; }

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
