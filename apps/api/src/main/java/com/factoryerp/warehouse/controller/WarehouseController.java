package com.factoryerp.warehouse.controller;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.warehouse.service.WarehouseService;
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
@RequestMapping("/api/warehouse")
public class WarehouseController {
    private final WarehouseService service;

    public WarehouseController(WarehouseService service) { this.service = service; }

    @GetMapping("/stock")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseService.StockBalanceView getStock(
            @RequestParam UUID itemId, @RequestParam UUID locationId) {
        return service.getBalance(itemId, locationId);
    }

    @GetMapping("/inwards")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.InwardView> listInwards() { return service.listInwards(); }

    @PostMapping("/inwards")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.InwardView> recordInward(
            @Valid @RequestBody InwardInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.recordInward(input.toRequest(), actor.getAccountId()));
    }

    public record InwardInput(
            @NotNull UUID goodsReceiptId,
            @NotNull UUID goodsReceiptLineId,
            @NotNull UUID itemId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal sourceQuantity,
            @NotNull UUID sourceUnitId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal checkedQuantity,
            @NotNull UUID checkedUnitId,
            @NotNull UUID locationId,
            @Size(max = 20000) String discrepancyNote) {
        WarehouseService.InwardRequest toRequest() {
            return new WarehouseService.InwardRequest(goodsReceiptId, goodsReceiptLineId, itemId,
                    sourceQuantity, sourceUnitId, checkedQuantity, checkedUnitId, locationId, discrepancyNote);
        }
    }
}
