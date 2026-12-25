package com.factoryerp.warehouse.controller;

import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.sales.SalesCustomerReturnLookup;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnReceipt;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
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
    private final SalesCustomerReturnLookup salesReturns;

    public WarehouseCustomerReturnController(WarehouseCustomerReturnPort returns,
            SalesCustomerReturnLookup salesReturns) {
        this.returns = returns;
        this.salesReturns = salesReturns;
    }


    @GetMapping
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<CustomerReturnQueueView> listReportedReturns() {
        return salesReturns.listReportedReturns().stream().map(value -> {
            WarehouseCustomerReturnPort.ReturnReceiptSummary summary = returns.getSummary(value.id());
            return new CustomerReturnQueueView(value.id(), value.returnReference(), value.dispatchShipmentId(),
                    value.requestedQuantity(), summary.receivedBoxCount(),
                    summary.pendingQualityCount(), summary.qualityApprovedCount(),
                    summary.qualityRejectedCount());
        }).toList();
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

    public record CustomerReturnQueueView(UUID id, String returnReference, UUID dispatchShipmentId,
            java.math.BigDecimal requestedQuantity, long receivedBoxCount,
            long pendingQualityCount, long qualityApprovedCount, long qualityRejectedCount) {}

    public record ReceiveCustomerReturnInput(
            @NotNull UUID dispatchShipmentId,
            @NotEmpty List<@NotBlank @Size(max = 80) String> boxCodes) {}
}
