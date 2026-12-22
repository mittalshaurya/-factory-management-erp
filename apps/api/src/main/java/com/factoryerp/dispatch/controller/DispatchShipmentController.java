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

    @PostMapping
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView create(@Valid @RequestBody CreateShipment body,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.create(new DispatchShipmentService.CreateShipment(body.salesDispatchRequestReference(),
            body.salesOrderReference(),body.customerReference(),body.productReference(),body.orderQuantity(),
            body.plannedShipmentQuantity(),body.approvalReason()),actor.getAccountId(),actor.getRoleCode());
    }

    public record CreateShipment(
        @NotBlank @Size(max=120) String salesDispatchRequestReference,
        @NotBlank @Size(max=120) String salesOrderReference,
        @Size(max=120) String customerReference,
        @Size(max=120) String productReference,
        @NotNull @DecimalMin(value="0.001") BigDecimal orderQuantity,
        @NotNull @DecimalMin(value="0.001") BigDecimal plannedShipmentQuantity,
        @Size(max=500) String approvalReason) {}
}
