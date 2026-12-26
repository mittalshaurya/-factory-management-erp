package com.factoryerp.sales.controller;

import com.factoryerp.sales.service.SalesOrderService;
import com.factoryerp.sales.service.SalesSpecificationProductionMappingService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/sales/box-specifications")
public class BoxSpecificationController {
    private final SalesOrderService service;
    private final SalesSpecificationProductionMappingService productionMappings;

    public BoxSpecificationController(SalesOrderService service, SalesSpecificationProductionMappingService productionMappings) {
        this.service = service;
        this.productionMappings = productionMappings;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('sales:specifications:read')")
    public List<SalesOrderService.BoxSpecificationView> list(
            @RequestParam(required = false) Boolean active,
            @RequestParam(required = false) String q) {
        return service.listSpecifications(active, q);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('sales:specifications:read')")
    public SalesOrderService.BoxSpecificationView get(@PathVariable UUID id) {
        return service.getSpecification(id);
    }

    @GetMapping("/{id}/versions")
    @PreAuthorize("hasAuthority('sales:specifications:read')")
    public List<SalesOrderService.BoxSpecificationVersionView> versions(@PathVariable UUID id) {
        return service.specificationVersions(id);
    }

    @PostMapping
    @PreAuthorize("hasAuthority('sales:specifications:write')")
    public SalesOrderService.BoxSpecificationView create(
            @Valid @RequestBody CreateSpecificationInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.createSpecification(body.specificationCode(), body.name(), body.attributes(),
                body.changeReason(), user.getAccountId());
    }

    @PostMapping("/{id}/versions")
    @PreAuthorize("hasAuthority('sales:specifications:write')")
    public SalesOrderService.BoxSpecificationView addVersion(
            @PathVariable UUID id,
            @Valid @RequestBody AddSpecificationVersionInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return service.addSpecificationVersion(id, body.attributes(), body.changeReason(),
                body.version(), user.getAccountId());
    }

    @PostMapping("/{id}/production-mapping")
    @PreAuthorize("hasAuthority('sales:specifications:write')")
    public SalesSpecificationProductionMappingService.ProductionMappingView updateProductionMapping(
            @PathVariable UUID id,
            @Valid @RequestBody ProductionMappingInput body,
            @AuthenticationPrincipal ErpPrincipal user) {
        return productionMappings.update(id, body.finishedGoodItemId(), body.toLines(),
                body.changeReason(), user.getAccountId());
    }

    public record ProductionMaterialLineInput(
            @NotNull UUID rawMaterialItemId,
            @NotNull @DecimalMin(value = "0.000001") @Digits(integer = 14, fraction = 6) java.math.BigDecimal quantityPerFinishedBox,
            @NotBlank @Size(max = 20) String unitCode) {
        SalesSpecificationProductionMappingService.MaterialLineInput toInput() {
            return new SalesSpecificationProductionMappingService.MaterialLineInput(
                    rawMaterialItemId, quantityPerFinishedBox, unitCode);
        }
    }

    public record ProductionMappingInput(
            @NotNull UUID finishedGoodItemId,
            @NotEmpty @Size(max = 100) List<@Valid ProductionMaterialLineInput> billOfMaterials,
            @NotBlank @Size(max = 500) String changeReason) {
        List<SalesSpecificationProductionMappingService.MaterialLineInput> toLines() {
            return billOfMaterials.stream().map(ProductionMaterialLineInput::toInput).toList();
        }
    }

    public record CreateSpecificationInput(
            @NotBlank @Size(max = 64) String specificationCode,
            @NotBlank @Size(max = 180) String name,
            Map<String, Object> attributes,
            @Size(max = 500) String changeReason) {}

    public record AddSpecificationVersionInput(
            Map<String, Object> attributes,
            @NotBlank @Size(max = 500) String changeReason,
            @NotNull @PositiveOrZero Long version) {}
}
