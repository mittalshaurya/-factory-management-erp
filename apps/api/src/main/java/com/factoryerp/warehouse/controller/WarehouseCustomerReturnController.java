package com.factoryerp.warehouse.controller;

import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnReceipt;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/warehouse/customer-returns")
public class WarehouseCustomerReturnController {
    private final WarehouseCustomerReturnPort returns;

    public WarehouseCustomerReturnController(WarehouseCustomerReturnPort returns) {
        this.returns = returns;
    }

    @PostMapping("/{returnId}/receipts")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<List<CustomerReturnReceipt>> receive(
            @PathVariable UUID returnId, @Valid @RequestBody ReceiveCustomerReturnInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
                returns.receive(returnId, input.dispatchShipmentId(), input.boxCodes(), actor.getAccountId()));
    }

    @GetMapping("/{returnId}/receipts")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<CustomerReturnReceipt> list(@PathVariable UUID returnId) {
        return returns.listForReturn(returnId);
    }

    public record ReceiveCustomerReturnInput(
            @NotNull UUID dispatchShipmentId,
            @NotEmpty List<@NotBlank @Size(max = 80) String> boxCodes) {}
}
