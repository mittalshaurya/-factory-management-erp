package com.factoryerp.purchases.controller;

import com.factoryerp.purchases.service.PurchaseService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/purchases")
public class PurchaseController {
    private final PurchaseService service;

    public PurchaseController(PurchaseService service) {
        this.service = service;
    }

    @GetMapping("/suppliers")
    @PreAuthorize("hasAuthority('purchases:read')")
    public List<PurchaseService.SupplierView> listSuppliers() {
        return service.listSuppliers();
    }

    @PostMapping("/suppliers")
    @PreAuthorize("hasAuthority('purchases:write')")
    public ResponseEntity<PurchaseService.SupplierView> createSupplier(
            @Valid @RequestBody SupplierInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.createSupplier(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/suppliers/{id}")
    @PreAuthorize("hasAuthority('purchases:read')")
    public PurchaseService.SupplierView getSupplier(@PathVariable UUID id) {
        return service.getSupplier(id);
    }

    @PutMapping("/suppliers/{id}")
    @PreAuthorize("hasAuthority('purchases:write')")
    public PurchaseService.SupplierView updateSupplier(
            @PathVariable UUID id,
            @Valid @RequestBody SupplierInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.updateSupplier(id, input.toRequest(), actor.getAccountId());
    }

    public record SupplierInput(
            @NotBlank @Size(max = 40) String code,
            @NotBlank @Size(max = 180) String name,
            @Size(max = 150) String contactPerson,
            @Size(max = 30) String phone,
            @Email @Size(max = 254) String email,
            @Size(max = 4000) String address,
            @Size(max = 20000) String notes,
            Boolean active) {
        PurchaseService.SupplierRequest toRequest() {
            return new PurchaseService.SupplierRequest(code, name, contactPerson, phone,
                    email, address, notes, active);
        }
    }
}
