package com.factoryerp.masterdata.controller;

import com.factoryerp.masterdata.service.MasterDataService;
import com.factoryerp.masterdata.service.MachineRegistryService;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/masters")
public class MasterDataController {
    private final MasterDataService service;
    private final MachineRegistryService machines;

    public MasterDataController(MasterDataService service, MachineRegistryService machines) {
        this.service = service;
        this.machines = machines;
    }

    @GetMapping("/units")
    @PreAuthorize("hasAuthority('master:read')")
    public List<MasterDataService.UnitView> listUnits() {
        return service.listUnits();
    }

    @PostMapping("/units")
    @PreAuthorize("hasAuthority('master:write')")
    public ResponseEntity<MasterDataService.UnitView> createUnit(
            @Valid @RequestBody UnitInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.createUnit(input.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/units/{id}")
    @PreAuthorize("hasAuthority('master:write')")
    public MasterDataService.UnitView updateUnit(
            @PathVariable UUID id,
            @Valid @RequestBody UnitInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.updateUnit(id, input.toRequest(), actor.getAccountId());
    }

    @GetMapping("/items")
    @PreAuthorize("hasAuthority('master:read')")
    public List<MasterDataService.ItemView> listItems() {
        return service.listItems();
    }

    @PostMapping("/items")
    @PreAuthorize("hasAuthority('master:write')")
    public ResponseEntity<MasterDataService.ItemView> createItem(
            @Valid @RequestBody ItemInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.createItem(input.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/items/{id}")
    @PreAuthorize("hasAuthority('master:write')")
    public MasterDataService.ItemView updateItem(
            @PathVariable UUID id,
            @Valid @RequestBody ItemInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.updateItem(id, input.toRequest(), actor.getAccountId());
    }

    @GetMapping("/machines")
    @PreAuthorize("hasAuthority('master:read')")
    public List<MachineRegistryService.MachineView> listMachines() {
        return machines.listMachines();
    }

    @PostMapping("/machines")
    @PreAuthorize("hasAuthority('master:write')")
    public ResponseEntity<MachineRegistryService.MachineView> createMachine(
            @Valid @RequestBody MachineInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(machines.createMachine(input.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/machines/{id}")
    @PreAuthorize("hasAuthority('master:write')")
    public MachineRegistryService.MachineView updateMachine(
            @PathVariable UUID id,
            @Valid @RequestBody MachineUpdateInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return machines.updateMachine(id, input.toRequest(), actor.getAccountId());
    }

    @GetMapping("/items/{id}/conversions")
    @PreAuthorize("hasAuthority('master:read')")
    public List<MasterDataService.ConversionView> listConversions(@PathVariable UUID id) {
        return service.listConversions(id);
    }

    @PostMapping("/items/{id}/conversions")
    @PreAuthorize("hasAuthority('master:write')")
    public ResponseEntity<MasterDataService.ConversionView> addConversion(
            @PathVariable UUID id,
            @Valid @RequestBody ConversionInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.addConversion(id, input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/locations")
    @PreAuthorize("hasAuthority('master:read')")
    public List<MasterDataService.LocationView> listLocations() {
        return service.listLocations();
    }

    @PostMapping("/locations")
    @PreAuthorize("hasAuthority('master:write')")
    public ResponseEntity<MasterDataService.LocationView> createLocation(
            @Valid @RequestBody LocationInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.createLocation(input.toRequest(), actor.getAccountId()));
    }

    @PutMapping("/locations/{id}")
    @PreAuthorize("hasAuthority('master:write')")
    public MasterDataService.LocationView updateLocation(
            @PathVariable UUID id,
            @Valid @RequestBody LocationInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.updateLocation(id, input.toRequest(), actor.getAccountId());
    }

    public record MachineInput(
            @NotBlank @Size(max = 64) String machineCode,
            @NotBlank @Size(max = 180) String name,
            @NotBlank @Size(max = 60) String machineType,
            @Size(max = 120) String manufacturer,
            @Size(max = 120) String modelNumber,
            @Size(max = 120) String serialNumber,
            @Size(max = 20000) String specificationNotes,
            java.time.LocalDate installationDate,
            @Size(max = 200) String locationDescription) {
        MachineRegistryService.MachineRequest toRequest() {
            return new MachineRegistryService.MachineRequest(machineCode, name, machineType, manufacturer,
                    modelNumber, serialNumber, specificationNotes, installationDate, locationDescription);
        }
    }

    public record MachineUpdateInput(
            @NotBlank @Size(max = 180) String name,
            @NotBlank @Size(max = 60) String machineType,
            @Size(max = 120) String manufacturer,
            @Size(max = 120) String modelNumber,
            @Size(max = 120) String serialNumber,
            @Size(max = 20000) String specificationNotes,
            java.time.LocalDate installationDate,
            @Size(max = 200) String locationDescription,
            Boolean active) {
        MachineRegistryService.MachineUpdateRequest toRequest() {
            return new MachineRegistryService.MachineUpdateRequest(name, machineType, manufacturer,
                    modelNumber, serialNumber, specificationNotes, installationDate, locationDescription, active);
        }
    }

    public record UnitInput(
            @NotBlank @Size(max = 32) String code,
            @NotBlank @Size(max = 100) String name,
            @Min(0) @Max(6) Integer decimalPlaces,
            Boolean active) {
        MasterDataService.UnitRequest toRequest() {
            return new MasterDataService.UnitRequest(code, name, decimalPlaces, active);
        }
    }

    public record ItemInput(
            @NotBlank @Size(max = 64) String code,
            @NotBlank @Size(max = 180) String name,
            @Size(max = 100) String category,
            @NotNull ItemType itemType,
            @NotNull UUID baseUnitId,
            @Size(max = 20000) String specificationNotes,
            Boolean active) {
        MasterDataService.ItemRequest toRequest() {
            return new MasterDataService.ItemRequest(code, name, category, itemType, baseUnitId,
                    specificationNotes, active);
        }
    }

    public record ConversionInput(
            @NotNull UUID unitId,
            @NotNull @DecimalMin("0.000001") @Digits(integer = 14, fraction = 6) BigDecimal factorToBase) {
        MasterDataService.ConversionRequest toRequest() {
            return new MasterDataService.ConversionRequest(unitId, factorToBase);
        }
    }

    public record LocationInput(
            @NotBlank @Size(max = 40) String code,
            @NotBlank @Size(max = 120) String name,
            @NotBlank @Size(max = 60) String locationType,
            UUID parentId,
            @Size(max = 20000) String description,
            Boolean active) {
        MasterDataService.LocationRequest toRequest() {
            return new MasterDataService.LocationRequest(code, name, locationType, parentId,
                    description, active);
        }
    }
}
