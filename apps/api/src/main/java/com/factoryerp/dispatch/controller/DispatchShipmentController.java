package com.factoryerp.dispatch.controller;

import com.factoryerp.dispatch.service.DispatchShipmentService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/dispatch/shipments")
public class DispatchShipmentController {
    private final DispatchShipmentService service;
    public DispatchShipmentController(DispatchShipmentService service){this.service=service;}

    @GetMapping
    @PreAuthorize("hasAuthority('dispatch:read')")
    public List<DispatchShipmentService.ShipmentView> list(){return service.list();}

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('dispatch:read')")
    public DispatchShipmentService.ShipmentView get(@PathVariable UUID id){return service.get(id);}

    @PutMapping("/{id}/transport")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView assignTransport(@PathVariable UUID id,
            @Valid @RequestBody AssignTransport body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.assignTransport(id, new DispatchShipmentService.AssignTransport(
                body.transporterReference(), body.transporterSnapshot(),
                body.vehicleReference(), body.vehicleSnapshot(),
                body.driverReference(), body.driverSnapshot()), actor.getAccountId());
    }

    @PutMapping("/{id}/delivery-challan")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView recordDeliveryChallan(@PathVariable UUID id,
            @Valid @RequestBody DeliveryChallan body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.recordDeliveryChallan(id, body.challanReference(), actor.getAccountId());
    }

    @PutMapping("/{id}/cancel")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView cancel(@PathVariable UUID id,
            @Valid @RequestBody CancelShipment body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.cancel(id, new DispatchShipmentService.CancelShipment(
                body.salesCancellationReference(), body.warehouseReservationReleaseReference(), body.approvalReason()),
                actor.getAccountId(), actor.getRoleCode());
    }

    @PostMapping
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView create(@Valid @RequestBody CreateShipment body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.create(new DispatchShipmentService.CreateShipment(body.salesDispatchRequestReference(),
            body.salesOrderReference(),body.customerReference(),body.productReference(),body.orderQuantity(),
            body.plannedShipmentQuantity(),body.approvalReason()),actor.getAccountId(),actor.getRoleCode());
    }

    public record AssignTransport(
        @NotBlank @Size(max=120) String transporterReference,
        @NotNull Map<String,String> transporterSnapshot,
        @NotBlank @Size(max=120) String vehicleReference,
        @NotNull Map<String,String> vehicleSnapshot,
        @NotBlank @Size(max=120) String driverReference,
        @NotNull Map<String,String> driverSnapshot) {}
    public record DeliveryChallan(@NotBlank @Size(max=120) String challanReference) {}
    public record CancelShipment(@Size(max=120) String salesCancellationReference,
            @Size(max=120) String warehouseReservationReleaseReference, @Size(max=500) String approvalReason) {}
    public record CreateShipment(
        @NotBlank @Size(max=120) String salesDispatchRequestReference,
        @NotBlank @Size(max=120) String salesOrderReference,
        @Size(max=120) String customerReference,
        @Size(max=120) String productReference,
        @NotNull @DecimalMin(value="0.001") BigDecimal orderQuantity,
        @NotNull @DecimalMin(value="0.001") BigDecimal plannedShipmentQuantity,
        @Size(max=500) String approvalReason) {}
}
