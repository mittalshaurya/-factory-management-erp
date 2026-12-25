package com.factoryerp.warehouse.controller;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.warehouse.service.WarehouseFinishedBoxService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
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
@RequestMapping("/api/warehouse")
public class WarehouseFinishedBoxController {
    private final WarehouseFinishedBoxService service;

    public WarehouseFinishedBoxController(WarehouseFinishedBoxService service) {
        this.service = service;
    }

    @PostMapping("/finished-box-batches")
    @PreAuthorize("hasAuthority('warehouse:write')")
    public ResponseEntity<WarehouseFinishedBoxService.FinishedBoxBatchView> receiveBatch(
            @Valid @RequestBody ReceiveFinishedBoxBatchInput input,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.receiveBatch(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/finished-box-batches")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public List<WarehouseFinishedBoxService.FinishedBoxBatchView> listBatches() {
        return service.listBatches();
    }

    @GetMapping("/finished-box-batches/{id}")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseFinishedBoxService.FinishedBoxBatchView getBatch(@PathVariable UUID id) {
        return service.getBatch(id);
    }

    @GetMapping("/finished-boxes/{boxCode}")
    @PreAuthorize("hasAuthority('warehouse:read')")
    public WarehouseFinishedBoxService.FinishedBoxView scanBox(@PathVariable String boxCode) {
        return service.scanBox(boxCode);
    }

    @GetMapping("/finished-boxes/pending-quality")
    @PreAuthorize("hasAuthority('quality:read')")
    public List<WarehouseFinishedBoxService.PendingQualityBoxView> listPendingQualityBoxes() {
        return service.listPendingQualityBoxes();
    }

    public record ReceiveFinishedBoxBatchInput(
            @NotBlank @Size(max = 80) String batchReference,
            @NotBlank @Size(max = 120) String productionJobCardReference,
            @NotNull UUID itemId,
            @NotNull UUID locationId,
            @NotNull @Min(1) @Max(5000) Integer boxCount) {
        WarehouseFinishedBoxService.ReceiveBatchRequest toRequest() {
            return new WarehouseFinishedBoxService.ReceiveBatchRequest(
                    batchReference, productionJobCardReference, itemId, locationId, boxCount);
        }
    }
}
