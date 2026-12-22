package com.factoryerp.warehouse.controller;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.warehouse.service.WarehouseStockService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/warehouse")
public class WarehouseController {
    private final WarehouseStockService service;

    public WarehouseController(WarehouseStockService service) {
        this.service = service;
    }

    @GetMapping("/stock")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseStockService.StockBalanceView> stock(
            @RequestParam UUID itemId, @RequestParam(required = false) UUID locationId) {
        return service.stock(itemId, locationId);
    }

    @GetMapping("/movements")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseStockService.MovementView> movements(
            @RequestParam(required = false) UUID itemId,
            @RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to) {
        return service.movements(itemId, from, to);
    }

    @PostMapping("/issues")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.MovementView issue(
            @Valid @RequestBody IssueInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.issue(new WarehouseStockService.IssueRequest(input.itemId(), input.reelId(),
                input.sourceLocationId(), input.quantityBase(), input.sourceType(), input.sourceId(),
                input.idempotencyKey(), input.reason()), actor.getAccountId());
    }

    @PostMapping("/transfers")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.MovementView transfer(
            @Valid @RequestBody TransferInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.transfer(new WarehouseStockService.TransferRequest(input.itemId(), input.reelId(),
                input.sourceLocationId(), input.destinationLocationId(), input.quantityBase(),
                input.sourceId(), input.idempotencyKey(), input.reason()), actor.getAccountId());
    }

    @PostMapping("/reservations")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.ReservationView reserve(
            @Valid @RequestBody ReservationInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.reserve(new WarehouseStockService.ReservationRequest(input.itemId(), input.reelId(),
                input.locationId(), input.sourceType(), input.sourceId(), input.quantityBase(),
                input.idempotencyKey(), input.reason()), actor.getAccountId());
    }

    @PostMapping("/reservations/{id}/release")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.ReservationView release(
            @PathVariable UUID id, @RequestBody(required = false) CloseReservationInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.closeReservation(id, false, input == null ? null : input.reason(), actor.getAccountId());
    }

    @PostMapping("/reservations/{id}/consume")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.ReservationView consume(
            @PathVariable UUID id, @RequestBody(required = false) CloseReservationInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.closeReservation(id, true, input == null ? null : input.reason(), actor.getAccountId());
    }

    @PostMapping("/adjustments")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.MovementView adjust(
            @Valid @RequestBody AdjustmentInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.adjust(new WarehouseStockService.AdjustmentRequest(input.itemId(), input.reelId(),
                input.locationId(), input.deltaBase(), input.sourceId(), input.idempotencyKey(),
                input.reason()), actor.getAccountId());
    }

    @GetMapping("/reservations")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseStockService.ReservationView> reservations(
            @RequestParam(required = false) UUID itemId) {
        return service.reservations(itemId);
    }

    @GetMapping("/stocktakes")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseStockService.StocktakeView> stocktakes(
            @RequestParam(required = false) String status) {
        return service.listStocktakes(status);
    }

    @GetMapping("/stocktakes/{id}")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseStockService.StocktakeView stocktake(@PathVariable UUID id) {
        return service.getStocktake(id);
    }

    @PostMapping("/stocktakes")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.StocktakeView createStocktake(
            @Valid @RequestBody StocktakeInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        List<WarehouseStockService.StocktakeLineRequest> lines = input.lines().stream()
                .map(line -> new WarehouseStockService.StocktakeLineRequest(
                        line.itemId(), line.locationId(), line.reelId(), line.physicalQuantityBase()))
                .toList();
        return service.createStocktake(new WarehouseStockService.StocktakeRequest(input.stocktakeDate(), lines),
                actor.getAccountId());
    }

    @PostMapping("/stocktakes/{id}/submit")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.StocktakeView submitStocktake(
            @PathVariable UUID id, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.submitStocktake(id, actor.getAccountId());
    }

    @PostMapping("/stocktakes/{id}/review")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.StocktakeView reviewStocktake(
            @PathVariable UUID id, @Valid @RequestBody StocktakeReviewInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.reviewStocktake(id, input.approve(), input.reviewNote(), actor.getAccountId());
    }

    @PostMapping("/movements/{id}/reverse")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseStockService.MovementView reverseMovement(
            @PathVariable UUID id, @Valid @RequestBody ReversalInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.reverseMovement(id, input.reason(), input.idempotencyKey(), actor.getAccountId());
    }

    public record IssueInput(
            @NotNull UUID itemId, UUID reelId, @NotNull UUID sourceLocationId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantityBase,
            @NotBlank @Size(max = 40) String sourceType, @NotNull UUID sourceId,
            @NotBlank @Size(max = 160) String idempotencyKey, @NotBlank @Size(max = 500) String reason) {}

    public record TransferInput(
            @NotNull UUID itemId, UUID reelId, @NotNull UUID sourceLocationId,
            @NotNull UUID destinationLocationId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantityBase,
            UUID sourceId, @NotBlank @Size(max = 160) String idempotencyKey,
            @NotBlank @Size(max = 500) String reason) {}

    public record ReservationInput(
            @NotNull UUID itemId, UUID reelId, @NotNull UUID locationId,
            @NotBlank @Size(max = 40) String sourceType, @NotNull UUID sourceId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantityBase,
            @NotBlank @Size(max = 160) String idempotencyKey, @NotBlank @Size(max = 500) String reason) {}

    public record AdjustmentInput(
            @NotNull UUID itemId, UUID reelId, @NotNull UUID locationId,
            @NotNull @Digits(integer = 14, fraction = 6) BigDecimal deltaBase,
            UUID sourceId, @NotBlank @Size(max = 160) String idempotencyKey,
            @NotBlank @Size(max = 500) String reason) {}

    public record StocktakeInput(@NotNull LocalDate stocktakeDate,
                                 @NotEmpty @Size(max = 1000) List<@Valid StocktakeLineInput> lines) {}
    public record StocktakeLineInput(@NotNull UUID itemId, @NotNull UUID locationId, UUID reelId,
                                     @NotNull @DecimalMin("0.000000") @Digits(integer = 14, fraction = 6)
                                     BigDecimal physicalQuantityBase) {}
    public record StocktakeReviewInput(boolean approve, @Size(max = 1000) String reviewNote) {}
    public record ReversalInput(@NotBlank @Size(max = 160) String idempotencyKey,
                                @NotBlank @Size(max = 500) String reason) {}
    public record CloseReservationInput(@Size(max = 500) String reason) {}
}
