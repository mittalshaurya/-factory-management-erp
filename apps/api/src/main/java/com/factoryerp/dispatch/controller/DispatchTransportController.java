package com.factoryerp.dispatch.controller;

import com.factoryerp.dispatch.service.DispatchShipmentService;
import com.factoryerp.dispatch.service.DispatchTransportMasterService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;

@RestController
public class DispatchTransportController {
    private final DispatchTransportMasterService master;
    private final DispatchShipmentService shipments;
    public DispatchTransportController(DispatchTransportMasterService master,DispatchShipmentService shipments){this.master=master;this.shipments=shipments;}

    @GetMapping("/api/dispatch/transporters") @PreAuthorize("hasAuthority('dispatch:read')")
    public List<DispatchTransportMasterService.TransporterView> transporters(){return master.listTransporters();}
    @PutMapping("/api/dispatch/transporters/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.TransporterView updateTransporter(@PathVariable UUID id,@Valid @RequestBody TransporterInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.updateTransporter(id,r.name(),r.contactName(),r.phone(),r.email(),actor.getAccountId());}
    @PostMapping("/api/dispatch/transporters") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.TransporterView createTransporter(@Valid @RequestBody TransporterInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.createTransporter(r.name(),r.contactName(),r.phone(),r.email(),actor.getAccountId());}

    @GetMapping("/api/dispatch/vehicles") @PreAuthorize("hasAuthority('dispatch:read')")
    public List<DispatchTransportMasterService.VehicleView> vehicles(@RequestParam(required=false) UUID transporterId){return master.listVehicles(transporterId);}
    @PutMapping("/api/dispatch/vehicles/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.VehicleView updateVehicle(@PathVariable UUID id,@Valid @RequestBody VehicleInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.updateVehicle(id,r.registrationNumber(),r.vehicleType(),r.capacityBoxes(),r.transporterId(),actor.getAccountId());}
    @PostMapping("/api/dispatch/vehicles") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.VehicleView createVehicle(@Valid @RequestBody VehicleInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.createVehicle(r.registrationNumber(),r.vehicleType(),r.capacityBoxes(),r.transporterId(),actor.getAccountId());}

    @GetMapping("/api/dispatch/drivers") @PreAuthorize("hasAuthority('dispatch:read')")
    public List<DispatchTransportMasterService.DriverView> drivers(@RequestParam(required=false) UUID transporterId){return master.listDrivers(transporterId);}
    @PutMapping("/api/dispatch/drivers/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.DriverView updateDriver(@PathVariable UUID id,@Valid @RequestBody DriverInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.updateDriver(id,r.name(),r.phone(),r.transporterId(),actor.getAccountId());}
    @PostMapping("/api/dispatch/drivers") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public DispatchTransportMasterService.DriverView createDriver(@Valid @RequestBody DriverInput r,@AuthenticationPrincipal ErpPrincipal actor){return master.createDriver(r.name(),r.phone(),r.transporterId(),actor.getAccountId());}

    @DeleteMapping("/api/dispatch/transporters/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public void deactivateTransporter(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal actor){master.deactivate("transporter",id,actor.getAccountId());}
    @DeleteMapping("/api/dispatch/vehicles/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public void deactivateVehicle(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal actor){master.deactivate("vehicle",id,actor.getAccountId());}
    @DeleteMapping("/api/dispatch/drivers/{id}") @PreAuthorize("hasAuthority('dispatch:transport:manage')")
    public void deactivateDriver(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal actor){master.deactivate("driver",id,actor.getAccountId());}

    @PutMapping("/api/dispatch/shipments/{shipmentId}/transport-master") @PreAuthorize("hasAuthority('dispatch:write')")
    public DispatchShipmentService.ShipmentView assignMasterTransport(@PathVariable UUID shipmentId,@Valid @RequestBody TransportAssignmentInput r,@AuthenticationPrincipal ErpPrincipal actor){
        var assignment=master.assignment(r.transporterId(),r.vehicleId(),r.driverId());
        var shipment=shipments.get(shipmentId);
        String capacity=assignment.vehicleSnapshot().get("capacityBoxes");
        if(capacity!=null&&!capacity.isBlank()
                && shipment.plannedShipmentQuantity().compareTo(new java.math.BigDecimal(capacity))>0)
            throw new com.factoryerp.common.ConflictException("Planned shipment quantity exceeds the selected vehicle's recorded box capacity.");
        return shipments.assignTransport(shipmentId,new DispatchShipmentService.AssignTransport(
                assignment.transporterReference(),assignment.transporterSnapshot(),assignment.vehicleReference(),
                assignment.vehicleSnapshot(),assignment.driverReference(),assignment.driverSnapshot()),actor.getAccountId());
    }

    public record TransporterInput(@NotBlank @Size(max=160) String name,@Size(max=120) String contactName,@Size(max=40) String phone,@Email @Size(max=160) String email){}
    public record VehicleInput(@NotBlank @Size(max=40) String registrationNumber,@NotBlank @Size(max=80) String vehicleType,@Min(1) @Max(100000) Integer capacityBoxes,UUID transporterId){}
    public record DriverInput(@NotBlank @Size(max=160) String name,@Size(max=40) String phone,UUID transporterId){}
    public record TransportAssignmentInput(@NotNull UUID transporterId,@NotNull UUID vehicleId,@NotNull UUID driverId){}
}
