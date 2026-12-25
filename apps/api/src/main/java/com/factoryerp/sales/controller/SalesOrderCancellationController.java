package com.factoryerp.sales.controller;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.sales.service.SalesOrderCancellationService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

/** Sales-owned endpoint; the cancellation service coordinates module-owned holds. */
@RestController
@RequestMapping("/api/sales/orders")
public class SalesOrderCancellationController {
    private final SalesOrderCancellationService cancellations;

    public SalesOrderCancellationController(SalesOrderCancellationService cancellations) {
        this.cancellations = cancellations;
    }

    @PostMapping("/{id}/cancel")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderCancellationService.CancellationView cancel(
            @PathVariable UUID id,
            @Valid @RequestBody CancelSalesOrderInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return cancellations.cancelAfterProductionStarted(id, body.reason(), user.getAccountId());
    }

    public record CancelSalesOrderInput(@NotBlank @Size(max = 1000) String reason) {}
}
