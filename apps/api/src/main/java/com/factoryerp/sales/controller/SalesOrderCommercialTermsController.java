package com.factoryerp.sales.controller;

import com.factoryerp.sales.service.SalesOrderCommercialTermsService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/sales/orders/{orderId}/commercial-terms")
public class SalesOrderCommercialTermsController {
    private final SalesOrderCommercialTermsService service;
    public SalesOrderCommercialTermsController(SalesOrderCommercialTermsService service){this.service=service;}
    @GetMapping @PreAuthorize("hasAuthority('sales:orders:read')")
    public List<SalesOrderCommercialTermsService.CommercialTermsView> history(@PathVariable UUID orderId){return service.history(orderId);}
    @PostMapping @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderCommercialTermsService.CommercialTermsView record(@PathVariable UUID orderId,
            @Valid @RequestBody CommercialTermsInput body,@AuthenticationPrincipal ErpPrincipal actor){
        return service.record(orderId,body.unitRate(),body.currencyCode(),body.reason(),actor.getAccountId());
    }
    public record CommercialTermsInput(@NotNull @DecimalMin("0.0") @Digits(integer=14,fraction=6) BigDecimal unitRate,
            @Pattern(regexp="[A-Z]{3}") String currencyCode,@NotBlank @Size(max=500) String reason){}
}
