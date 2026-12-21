package com.factoryerp.maintenance.api;

import com.factoryerp.maintenance.application.MaintenanceService;
import com.factoryerp.maintenance.application.MaintenanceService.BreakdownView;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/maintenance/breakdowns")
public class MaintenanceController {
    private final MaintenanceService service;
    public MaintenanceController(MaintenanceService service) { this.service = service; }

    @PostMapping
    @PreAuthorize("hasAuthority('maintenance:report')")
    public BreakdownView report(@Valid @RequestBody ReportBreakdownRequest request,
                                @AuthenticationPrincipal ErpPrincipal actor) {
        return service.report(request.machineReference(), request.problemDescription(), actor);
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

    public record ReportBreakdownRequest(
            @NotBlank @Size(max = 120) String machineReference,
            @NotBlank @Size(max = 2000) String problemDescription) {}
    public record AssignTechnicianRequest(@NotNull UUID technicianEmployeeId) {}
    public record MachineTestRequest(@NotNull Boolean operational, @Size(max = 2000) String note) {}
}
