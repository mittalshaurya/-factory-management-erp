package com.factoryerp.warehouse.controller;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort;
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

    @PostMapping("/transfers")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.TransferView> transferStock(
            @Valid @RequestBody TransferInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.transferStock(input.toRequest(), actor.getAccountId()));
    }



    @GetMapping("/dispatch-allocations/eligible-shipments")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseDispatchAllocationPort.EligibleDispatchShipment> listEligibleDispatchShipments() {
        return service.listEligibleDispatchShipments();
    }

    @GetMapping("/dispatch-allocations/{dispatchId}")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseDispatchAllocationPort.AllocationSnapshot getDispatchAllocation(@PathVariable UUID dispatchId) {
        return service.getDispatchAllocation(dispatchId);
    }

    @GetMapping("/dispatch-allocations/{dispatchId}/boxes")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseDispatchAllocationPort.AllocatedBox> listDispatchAllocationBoxes(@PathVariable UUID dispatchId) {
        return service.listDispatchAllocationBoxes(dispatchId);
    }

    @PostMapping("/dispatch-allocations")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseDispatchAllocationPort.AllocationSnapshot> allocateFinishedBoxesForDispatch(
            @Valid @RequestBody DispatchAllocationInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.allocateFinishedBoxesForDispatch(
                input.dispatchShipmentId(), input.batchId(), input.itemId(), input.locationId(), actor.getAccountId()));
    }

    @GetMapping("/movements")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.MovementView> listMovements(@RequestParam UUID itemId) {
        return service.listMovements(itemId);
    }

    @GetMapping("/stock")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseService.StockBalanceView getStock(
            @RequestParam UUID itemId, @RequestParam UUID locationId) {
        return service.getBalance(itemId, locationId);
    }

    @GetMapping("/inwards")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.InwardView> listInwards() { return service.listInwards(); }

    @GetMapping("/inwards/pending-quality")
    @PreAuthorize("hasAuthority('quality:read')")
    public List<WarehouseService.InwardView> listPendingQualityInwards() {
        return service.listPendingQualityInwards();
    }

    @PostMapping("/inwards")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.InwardView> recordInward(
            @Valid @RequestBody InwardInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.recordInward(input.toRequest(), actor.getAccountId()));
    }


    @PostMapping("/inwards/{id}/reels")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<List<WarehouseService.ReelView>> registerInwardReels(
            @PathVariable UUID id, @Valid @RequestBody RegisterReelsInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.registerInwardReels(id,
                input.reels().stream().map(r -> new WarehouseService.ReelInput(r.reelLabel(), r.quantity())).toList(),
                actor.getAccountId()));
    }

    @GetMapping("/inwards/{id}/reels")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.ReelView> listInwardReels(@PathVariable UUID id) {
        return service.listInwardReels(id);
    }

    @GetMapping("/reels/{id}/balance")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseService.ReelBalanceView getReelBalance(@PathVariable UUID id, @RequestParam UUID locationId) {
        return service.getReelBalance(id, locationId);
    }


    @GetMapping("/material-issues/job-cards")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.IssueableJobCardView> listIssueableJobCards() {
        return service.listIssueableJobCards();
    }

    @GetMapping("/reels/available")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.ReelBalanceView> listAvailableReels(@RequestParam UUID locationId) {
        return service.listAvailableReels(locationId);
    }

    @PostMapping("/material-issues")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.MovementView> issueMaterialToJobCard(
            @Valid @RequestBody MaterialIssueInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.issueMaterialToJobCard(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/material-issues")
    @PreAuthorize("hasAnyAuthority('warehouse:read','production:read')")
    public List<WarehouseService.MovementView> listMaterialIssues(@RequestParam UUID jobCardId) {
        return service.listMaterialIssues(jobCardId);
    }

    @PostMapping("/material-issues/{movementId}/reverse")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.MovementView> reverseMaterialIssue(
            @PathVariable UUID movementId, @Valid @RequestBody ReviewInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.reverseMaterialIssue(movementId, input.reason(), actor.getAccountId()));
    }

    @PostMapping("/maintenance-spare-parts/{breakdownId}/{movementId}/reverse")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.MovementView> reverseMaintenanceSparePartIssue(
            @PathVariable UUID breakdownId, @PathVariable UUID movementId,
            @Valid @RequestBody ReviewInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
                service.reverseMaintenanceSparePartIssue(breakdownId, movementId, input.reason(), actor.getAccountId()));
    }

    @GetMapping("/stocktakes")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseService.StocktakeView> listStocktakes() {
        return service.listStocktakes();
    }

    @PostMapping("/stocktakes")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseService.StocktakeView> createStocktake(
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createStocktake(actor.getAccountId()));
    }

    @GetMapping("/stocktakes/{id}")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseService.StocktakeView getStocktake(@PathVariable UUID id) {
        return service.getStocktake(id);
    }

    @PostMapping("/stocktakes/{id}/lines")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseService.StocktakeView addStocktakeLine(
            @PathVariable UUID id, @Valid @RequestBody StocktakeLineInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.addStocktakeLine(id, input.toRequest(), actor.getAccountId());
    }

    @PostMapping("/stocktakes/{id}/submit")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseService.StocktakeView submitStocktake(
            @PathVariable UUID id, @AuthenticationPrincipal ErpPrincipal actor) {
        return service.submitStocktake(id, actor.getAccountId());
    }

    @PostMapping("/stocktakes/{id}/approve")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseService.StocktakeView approveStocktake(
            @PathVariable UUID id, @Valid @RequestBody ReviewInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.approveStocktake(id, input.reason(), actor.getAccountId());
    }

    @PostMapping("/stocktakes/{id}/reject")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public WarehouseService.StocktakeView rejectStocktake(
            @PathVariable UUID id, @Valid @RequestBody ReviewInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.rejectStocktake(id, input.reason(), actor.getAccountId());
    }

    public record TransferInput(
            @NotNull UUID itemId,
            @NotNull UUID sourceLocationId,
            @NotNull UUID destinationLocationId,
            UUID reelId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantity,
            @NotBlank @Size(max = 120) String idempotencyKey,
            @NotBlank @Size(max = 500) String reason) {
        WarehouseService.TransferRequest toRequest() {
            return new WarehouseService.TransferRequest(itemId, sourceLocationId, destinationLocationId,
                    reelId, quantity, idempotencyKey, reason);
        }
    }

    public record StocktakeLineInput(
            @NotNull UUID itemId,
            @NotNull UUID locationId,
            UUID reelId,
            @NotNull @DecimalMin(value = "0.0") @Digits(integer = 14, fraction = 6) BigDecimal physicalQuantity) {
        WarehouseService.StocktakeLineRequest toRequest() {
            return new WarehouseService.StocktakeLineRequest(itemId, locationId, reelId, physicalQuantity);
        }
    }

    public record ReviewInput(@NotBlank @Size(max = 500) String reason) {}
    public record DispatchAllocationInput(@NotNull UUID dispatchShipmentId, @NotNull UUID batchId, @NotNull UUID itemId, @NotNull UUID locationId) {}

    public record ReelRowInput(@NotBlank @Size(max = 120) String reelLabel,
                               @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantity) {}
    public record RegisterReelsInput(@NotEmpty @Size(max = 200) List<@Valid ReelRowInput> reels) {}
    public record MaterialIssueInput(@NotNull UUID jobCardId, @NotNull UUID reelId, @NotNull UUID locationId,
                                     @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) BigDecimal quantity,
                                     @NotBlank @Size(max = 160) String idempotencyKey, @NotBlank @Size(max = 500) String reason,
                                     @Size(max = 500) String fifoOverrideReason) {
        WarehouseService.MaterialIssueRequest toRequest() {
            return new WarehouseService.MaterialIssueRequest(jobCardId, reelId, locationId, quantity, idempotencyKey, reason, fifoOverrideReason);
        }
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
