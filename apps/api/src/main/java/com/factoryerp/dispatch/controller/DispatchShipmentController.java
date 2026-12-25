package com.factoryerp.dispatch.controller;

import com.factoryerp.dispatch.service.DispatchShipmentService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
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


    @PutMapping("/{id}/quality-pdi")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView recordQualityPdi(@PathVariable UUID id,
            @Valid @RequestBody PdiReference body, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.recordQualityPdi(id, body.reportId(), actor.getAccountId());
    }

    @PutMapping("/{id}/quality-override")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView overrideQuality(@PathVariable UUID id,
            @Valid @RequestBody QualityOverride body, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.overrideQuality(id, new DispatchShipmentService.QualityOverride(
                body.inspectionType(), body.reason()), actor.getAccountId(), actor.getRoleCode());
    }

    @PostMapping("/{id}/ready-to-load")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView markReadyToLoad(@PathVariable UUID id,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.markReadyToLoad(id, actor.getAccountId());
    }

    @PostMapping("/{id}/loading/start")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView startLoading(@PathVariable UUID id,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.startLoading(id, actor.getAccountId());
    }

    @PostMapping("/{id}/loading/scan-box")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView scanBox(@PathVariable UUID id,
            @Valid @RequestBody ScanBox body, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.scanBox(id, body.boxCode(), actor.getAccountId());
    }

    @PostMapping("/{id}/factory-exit")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView completeDispatch(@PathVariable UUID id,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.completeDispatch(id, actor.getAccountId());
    }


    @PutMapping("/{id}/transporter-delivery-status")
    @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView recordTransporterDeliveryStatus(@PathVariable UUID id,
            @Valid @RequestBody TransporterDeliveryStatusInput body, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.recordTransporterDeliveryStatus(id, new DispatchShipmentService.TransporterDeliveryUpdate(
                body.status(), body.evidenceReference(), body.notes()), actor.getAccountId());
    }

    @GetMapping("/{id}/warehouse-allocation/boxes")
    @PreAuthorize("hasAuthority('dispatch:read')")
    public List<com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort.AllocatedBox> listAllocatedBoxes(
            @PathVariable UUID id) {
        return service.listAllocatedBoxes(id);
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

    public record PdiReference(@NotNull UUID reportId) {}
    public record QualityOverride(@NotBlank @Pattern(regexp="(?i)^(BOX|VEHICLE)$") String inspectionType,
                @NotBlank @Size(max=500) String reason) {}
    public record ScanBox(@NotBlank @Size(max=80) String boxCode) {}
    public record TransporterDeliveryStatusInput(@NotBlank @Pattern(regexp="(?i)^(UPDATE_RECORDED|DELIVERY_REPORTED|DISCREPANCY_REPORTED)$") String status,
            @Size(max=120) String evidenceReference, @Size(max=500) String notes) {}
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
