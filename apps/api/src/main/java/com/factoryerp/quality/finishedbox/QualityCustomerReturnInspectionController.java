package com.factoryerp.quality.finishedbox;

import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnSnapshot;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/quality/customer-return-inspections")
public class QualityCustomerReturnInspectionController {
    private final QualityCustomerReturnInspectionService service;

    public QualityCustomerReturnInspectionController(QualityCustomerReturnInspectionService service) {
        this.service = service;
    }

    @GetMapping("/pending")
    @PreAuthorize("hasAuthority('quality:read')")
    public List<CustomerReturnSnapshot> pending() {
        return service.listPending();
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:finished-box:inspect')")
    public ResponseEntity<QualityCustomerReturnInspectionView> record(
            @Valid @RequestBody QualityCustomerReturnInspectionSubmission submission,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.record(submission, actor.getAccountId()));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityCustomerReturnInspectionView get(@PathVariable UUID id) {
        return service.get(id);
    }
}
