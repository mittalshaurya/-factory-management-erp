package com.factoryerp.dispatch.controller;

import com.factoryerp.dispatch.persistence.DispatchTransporterUpdate;
import com.factoryerp.dispatch.service.DispatchTransporterUpdateService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/dispatch/shipments/{shipmentId}/transporter-updates")
public class DispatchTransporterUpdateController {
    private final DispatchTransporterUpdateService service;

    public DispatchTransporterUpdateController(DispatchTransporterUpdateService service) {
        this.service = service;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('dispatch:read')")
    public List<DispatchTransporterUpdateService.TransporterUpdateView> list(@PathVariable UUID shipmentId) {
        return service.list(shipmentId);
    }

    @PostMapping
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchTransporterUpdateService.TransporterUpdateView record(
            @PathVariable UUID shipmentId,
            @Valid @RequestBody RecordTransporterUpdate body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.record(shipmentId, new DispatchTransporterUpdateService.RecordTransporterUpdate(
                body.updateType(),
                body.reportedStatus(),
                body.reportedLocation(),
                body.reportedAt(),
                body.discrepancyQuantity(),
                body.discrepancyNote(),
                body.evidenceReference()), actor.getAccountId());
    }

    public record RecordTransporterUpdate(
            @NotNull DispatchTransporterUpdate.UpdateType updateType,
            @Size(max = 80) String reportedStatus,
            @Size(max = 160) String reportedLocation,
            Instant reportedAt,
            @DecimalMin(value = "0.000") BigDecimal discrepancyQuantity,
            @Size(max = 1000) String discrepancyNote,
            @Size(max = 240) String evidenceReference) {}
}
