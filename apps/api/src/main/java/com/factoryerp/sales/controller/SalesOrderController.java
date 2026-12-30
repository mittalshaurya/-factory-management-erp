package com.factoryerp.sales.controller;

import com.factoryerp.sales.domain.CustomerCategory;
import com.factoryerp.sales.service.SalesOrderService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import org.springframework.http.ResponseEntity;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/sales/orders")
public class SalesOrderController {
    private final SalesOrderService service;

    public SalesOrderController(SalesOrderService service) {
        this.service = service;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public List<SalesOrderService.SalesOrderView> list(
            @RequestParam(required = false) CustomerCategory group,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) UUID customerId) {
        return service.listOrders(group, status, customerId);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public SalesOrderService.SalesOrderView get(@PathVariable UUID id) {
        return service.getOrder(id);
    }

    @GetMapping("/{id}/versions")
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public List<SalesOrderService.SalesOrderVersionView> versions(@PathVariable UUID id) {
        return service.orderVersions(id);
    }

    @GetMapping("/{id}/dispatch-requests")
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public List<SalesOrderService.SalesDispatchRequestView> dispatchRequests(@PathVariable UUID id) {
        return service.dispatchRequests(id);
    }

    @GetMapping("/{orderId}/dispatch-requests/{requestId}/delivery-confirmation")
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public SalesOrderService.SalesDeliveryConfirmationView deliveryConfirmation(
            @PathVariable UUID orderId, @PathVariable UUID requestId) {
        return service.getDeliveryConfirmation(orderId, requestId);
    }

    @PostMapping("/{orderId}/dispatch-requests/{requestId}/delivery-confirmation")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesDeliveryConfirmationView confirmDelivery(
            @PathVariable UUID orderId, @PathVariable UUID requestId,
            @Valid @RequestBody ConfirmDeliveryInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.confirmDelivery(orderId, requestId,
                new SalesOrderService.ConfirmDeliveryCommand(body.outcome(), body.deliveredQuantity(),
                        body.customerConfirmer(), body.evidenceReference(), body.customerFindings()),
                user.getAccountId());
    }

    @PostMapping("/{orderId}/dispatch-requests/{requestId}/delivery-resolution")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesDeliveryConfirmationView resolveDeliveryDiscrepancy(
            @PathVariable UUID orderId, @PathVariable UUID requestId,
            @Valid @RequestBody DeliveryResolutionInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.resolveDeliveryDiscrepancy(orderId, requestId,
                new SalesOrderService.DeliveryResolutionCommand(body.disposition(), body.accountedQuantity(),
                        body.reason(), body.reviewedEvidenceReference()),
                user.getAccountId(), user.getRoleCode());
    }

    @GetMapping("/{orderId}/customer-returns")
    @PreAuthorize("hasAuthority('sales:orders:read')")
    public List<SalesOrderService.SalesCustomerReturnView> customerReturns(@PathVariable UUID orderId) {
        return service.listCustomerReturns(orderId);
    }

    @PostMapping("/{orderId}/dispatch-requests/{requestId}/customer-returns")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public ResponseEntity<SalesOrderService.SalesCustomerReturnView> reportCustomerReturn(
            @PathVariable UUID orderId, @PathVariable UUID requestId,
            @Valid @RequestBody CustomerReturnInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.reportCustomerReturn(
                orderId, requestId, new SalesOrderService.CustomerReturnCommand(
                        body.requestedQuantity(), body.customerFindings(), body.evidenceReference()),
                user.getAccountId()));
    }

    @PostMapping("/{orderId}/customer-returns/{returnId}/resolution")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesCustomerReturnView resolveCustomerReturn(
            @PathVariable UUID orderId, @PathVariable UUID returnId,
            @Valid @RequestBody CustomerReturnResolutionInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.resolveCustomerReturn(orderId, returnId,
                new SalesOrderService.CustomerReturnResolutionCommand(
                        body.disposition(), body.accountedQuantity(), body.reason(),
                        body.reviewedEvidenceReference()),
                user.getAccountId(), user.getRoleCode());
    }

    @PostMapping("/{orderId}/dispatch-requests/{requestId}/cancel")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesDispatchRequestView cancelDispatchRequest(
            @PathVariable UUID orderId,
            @PathVariable UUID requestId,
            @Valid @RequestBody CancelDispatchRequestInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.cancelDispatchRequest(orderId, requestId, body.cancellationReference(),
                body.reason(), user.getAccountId(), user.getRoleCode());
    }

    @PostMapping("/{id}/dispatch-requests")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesDispatchRequestView createDispatchRequest(
            @PathVariable UUID id,
            @Valid @RequestBody CreateDispatchRequestInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.createDispatchRequest(id, body.plannedShipmentQuantity(), user.getAccountId());
    }

    @PostMapping
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesOrderView create(
            @Valid @RequestBody CreateOrderInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.createOrder(new SalesOrderService.CreateOrderCommand(
                body.salesOrderNumber(), body.customerId(), body.salesGroup(),
                body.boxSpecificationVersionId(), body.quantity(), body.quantityUnitId(),
                body.dueDate(), body.notes()), user.getAccountId());
    }

    @PostMapping("/{id}/confirm")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesOrderView confirm(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal user) {
        return service.confirmOrder(id,user.getAccountId());
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('sales:orders:write')")
    public SalesOrderService.SalesOrderView amend(
            @PathVariable UUID id,
            @Valid @RequestBody AmendOrderInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.amendOrder(id, new SalesOrderService.AmendOrderCommand(
                body.salesOrderNumber(), body.customerId(), body.salesGroup(),
                body.boxSpecificationVersionId(), body.quantity(), body.quantityUnitId(),
                body.dueDate(), body.notes(), body.changeReason(), body.version()), user.getAccountId());
    }

    public record CreateOrderInput(
            @Size(max = 60) String salesOrderNumber,
            @NotNull UUID customerId,
            @NotNull CustomerCategory salesGroup,
            @NotNull UUID boxSpecificationVersionId,
            @NotNull @DecimalMin(value = "0.001") BigDecimal quantity,
            @NotNull UUID quantityUnitId,
            @NotNull LocalDate dueDate,
            @Size(max = 4000) String notes) {}

    public record ConfirmDeliveryInput(
            @NotBlank @Pattern(regexp="(?i)^(DELIVERED|PARTIAL_DELIVERY|DISCREPANCY_REPORTED|FAILED|REFUSED)$")
            String outcome,
            @NotNull @DecimalMin(value = "0.000") @Digits(integer = 11, fraction = 3) BigDecimal deliveredQuantity,
            @NotBlank @Size(max = 160) String customerConfirmer,
            @Size(max = 240) String evidenceReference,
            @Size(max = 1000) String customerFindings) {}

    public record DeliveryResolutionInput(
            @NotBlank @Size(max = 120) String disposition,
            @NotNull @DecimalMin(value = "0.000") @Digits(integer = 11, fraction = 3) BigDecimal accountedQuantity,
            @NotBlank @Size(max = 1000) String reason,
            @Size(max = 240) String reviewedEvidenceReference) {}

    public record CustomerReturnInput(
            @NotNull @DecimalMin(value = "0.001") @Digits(integer = 11, fraction = 3)
            BigDecimal requestedQuantity,
            @NotBlank @Size(max = 1000) String customerFindings,
            @Size(max = 240) String evidenceReference) {}

    public record CustomerReturnResolutionInput(
            @NotBlank @Pattern(regexp = "(?i)^(REDELIVER|CREDIT)$") String disposition,
            @NotNull @DecimalMin(value = "0.000") @Digits(integer = 11, fraction = 3)
            BigDecimal accountedQuantity,
            @NotBlank @Size(max = 1000) String reason,
            @Size(max = 240) String reviewedEvidenceReference) {}

    public record CancelDispatchRequestInput(
            @NotBlank @Size(max = 120) String cancellationReference,
            @NotBlank @Size(max = 500) String reason) {}

    public record CreateDispatchRequestInput(
            @NotNull @DecimalMin(value = "0.001") BigDecimal plannedShipmentQuantity) {}

    public record AmendOrderInput(
            @Size(max = 60) String salesOrderNumber,
            UUID customerId,
            CustomerCategory salesGroup,
            UUID boxSpecificationVersionId,
            @DecimalMin(value = "0.001") BigDecimal quantity,
            UUID quantityUnitId,
            LocalDate dueDate,
            @Size(max = 4000) String notes,
            @NotBlank @Size(max = 500) String changeReason,
            @NotNull @PositiveOrZero Long version) {}
}
