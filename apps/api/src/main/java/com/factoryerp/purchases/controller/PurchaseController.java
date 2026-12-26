package com.factoryerp.purchases.controller;

import com.factoryerp.purchases.domain.PurchaseLineCategory;
import com.factoryerp.purchases.service.PurchaseService;
import com.factoryerp.purchases.service.SupplierService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/purchases")
public class PurchaseController {
    private final SupplierService supplierService;
    private final PurchaseService purchaseService;

    public PurchaseController(SupplierService supplierService, PurchaseService purchaseService) {
        this.supplierService = supplierService;
        this.purchaseService = purchaseService;
    }

    @GetMapping("/suppliers")
    @PreAuthorize("hasAuthority('purchases:read')")
    public List<SupplierService.SupplierView> listSuppliers() { return supplierService.listSuppliers(); }

    @PostMapping("/suppliers")
    @PreAuthorize("hasAuthority('purchases:write')")
    public ResponseEntity<SupplierService.SupplierView> createSupplier(
            @Valid @RequestBody SupplierInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(supplierService.createSupplier(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/suppliers/{id}")
    @PreAuthorize("hasAuthority('purchases:read')")
    public SupplierService.SupplierView getSupplier(@PathVariable UUID id) {
        return supplierService.getSupplier(id);
    }

    @PutMapping("/suppliers/{id}")
    @PreAuthorize("hasAuthority('purchases:write')")
    public SupplierService.SupplierView updateSupplier(@PathVariable UUID id,
            @Valid @RequestBody SupplierInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return supplierService.updateSupplier(id, input.toRequest(), actor.getAccountId());
    }

    @GetMapping("/orders")
    @PreAuthorize("hasAuthority('purchases:read')")
    public List<PurchaseService.PurchaseOrderView> listOrders() { return purchaseService.listOrders(); }

    @PostMapping("/orders")
    @PreAuthorize("hasAuthority('purchases:write')")
    public ResponseEntity<PurchaseService.PurchaseOrderView> createOrder(
            @Valid @RequestBody PurchaseOrderInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(purchaseService.createOrder(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/orders/{id}")
    @PreAuthorize("hasAuthority('purchases:read')")
    public PurchaseService.PurchaseOrderView getOrder(@PathVariable UUID id) {
        return purchaseService.getOrder(id);
    }

    @GetMapping("/receipts")
    @PreAuthorize("hasAuthority('purchases:read')")
    public List<PurchaseService.GoodsReceiptView> listReceipts(
            @RequestParam(required = false) UUID purchaseOrderId) {
        return purchaseService.listReceipts(purchaseOrderId);
    }

    @PostMapping("/receipts")
    @PreAuthorize("hasAuthority('purchases:write')")
    public ResponseEntity<PurchaseService.GoodsReceiptView> createReceipt(
            @Valid @RequestBody GoodsReceiptInput input, @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(purchaseService.createReceipt(input.toRequest(), actor.getAccountId()));
    }

    @GetMapping("/receipts/{id}")
    @PreAuthorize("hasAuthority('purchases:read')")
    public PurchaseService.GoodsReceiptView getReceipt(@PathVariable UUID id) {
        return purchaseService.getReceipt(id);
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
        SupplierService.SupplierRequest toRequest() {
            return new SupplierService.SupplierRequest(code, name, contactPerson, phone, email, address, notes, active);
        }
    }

    public record PurchaseOrderInput(
            @NotNull UUID supplierId,
            @NotNull LocalDate orderDate,
            LocalDate expectedDeliveryDate,
            @Size(max = 20000) String notes,
            @NotEmpty List<@NotNull @Valid PurchaseOrderLineInput> lines) {
        PurchaseService.PurchaseOrderRequest toRequest() {
            return new PurchaseService.PurchaseOrderRequest(supplierId, orderDate, expectedDeliveryDate, notes,
                    lines.stream().map(PurchaseOrderLineInput::toRequest).toList());
        }
    }

    public record PurchaseOrderLineInput(
            @NotNull PurchaseLineCategory category,
            UUID itemId,
            @NotBlank @Size(max = 300) String description,
            @NotNull UUID unitId,
            @NotNull @DecimalMin("0.000001") @Digits(integer = 14, fraction = 6) BigDecimal orderedQuantity,
            @DecimalMin("0.0") @Digits(integer = 14, fraction = 6) BigDecimal unitRate,
            @Pattern(regexp = "[A-Z]{3}") String currencyCode) {
        public PurchaseOrderLineInput(PurchaseLineCategory category, UUID itemId, String description, UUID unitId, BigDecimal orderedQuantity) { this(category,itemId,description,unitId,orderedQuantity,null,"INR"); }
        PurchaseService.PurchaseOrderLineRequest toRequest() {
            return new PurchaseService.PurchaseOrderLineRequest(category, itemId, description, unitId, orderedQuantity, unitRate, currencyCode);
        }
    }

    public record GoodsReceiptInput(
            @NotNull UUID purchaseOrderId,
            @NotNull LocalDate receiptDate,
            @Size(max = 80) String supplierDocumentNumber,
            @Size(max = 20000) String notes,
            @NotEmpty List<@NotNull @Valid GoodsReceiptLineInput> lines) {
        PurchaseService.GoodsReceiptRequest toRequest() {
            return new PurchaseService.GoodsReceiptRequest(purchaseOrderId, receiptDate, supplierDocumentNumber, notes,
                    lines.stream().map(GoodsReceiptLineInput::toRequest).toList());
        }
    }

    public record GoodsReceiptLineInput(
            @NotNull UUID purchaseOrderLineId,
            @NotNull @DecimalMin("0.000001") @Digits(integer = 14, fraction = 6) BigDecimal receivedQuantity) {
        PurchaseService.GoodsReceiptLineRequest toRequest() {
            return new PurchaseService.GoodsReceiptLineRequest(purchaseOrderLineId, receivedQuantity);
        }
    }
}
