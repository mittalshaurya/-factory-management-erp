package com.factoryerp.sales.controller;

import com.factoryerp.sales.domain.CustomerCategory;
import com.factoryerp.sales.service.SalesCustomerService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/sales/customers")
public class SalesCustomerController {

    private final SalesCustomerService service;

    public SalesCustomerController(SalesCustomerService service) {
        this.service = service;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('sales:read')")
    public List<SalesCustomerService.CustomerView> list(
            @RequestParam(required = false) CustomerCategory category,
            @RequestParam(required = false) Boolean active,
            @RequestParam(required = false) String q) {
        return service.list(category, active, q);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('sales:read')")
    public SalesCustomerService.CustomerView get(@PathVariable UUID id) {
        return service.get(id);
    }

    @PostMapping
    @PreAuthorize("hasAuthority('sales:write')")
    public SalesCustomerService.CustomerView create(
            @Valid @RequestBody CreateCustomerInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.create(body.name(), body.category(), user.getAccountId());
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('sales:write')")
    public SalesCustomerService.CustomerView update(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateCustomerInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.update(id, body.name(), body.category(), body.version(), user.getAccountId());
    }

    @PatchMapping("/{id}/active")
    @PreAuthorize("hasAuthority('sales:write')")
    public SalesCustomerService.CustomerView setActive(
            @PathVariable UUID id,
            @Valid @RequestBody ActiveCustomerInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.setActive(id, body.active(), body.version(), body.reason(), user.getAccountId());
    }

    public record CreateCustomerInput(
            @NotBlank @Size(max = 150) String name,
            @NotNull CustomerCategory category) {}

    public record UpdateCustomerInput(
            @NotBlank @Size(max = 150) String name,
            @NotNull CustomerCategory category,
            @NotNull @PositiveOrZero Long version) {}

    public record ActiveCustomerInput(
            @NotNull Boolean active,
            @Size(max = 500) String reason,
            @NotNull @PositiveOrZero Long version) {}
}
