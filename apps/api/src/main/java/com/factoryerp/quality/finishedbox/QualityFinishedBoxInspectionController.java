package com.factoryerp.quality.finishedbox;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/quality/finished-box-inspections")
public class QualityFinishedBoxInspectionController {
    private final QualityFinishedBoxInspectionService inspections;

    public QualityFinishedBoxInspectionController(QualityFinishedBoxInspectionService inspections) {
        this.inspections = inspections;
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:finished-box:inspect')")
    public ResponseEntity<QualityFinishedBoxInspectionView> record(
            @Valid @RequestBody QualityFinishedBoxInspectionSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(inspections.record(submission, principal.getAccountId()));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityFinishedBoxInspectionView get(@PathVariable UUID id) {
        return inspections.get(id);
    }

    @GetMapping
    @PreAuthorize("hasAuthority('quality:read')")
    public List<QualityFinishedBoxInspectionView> listForBox(@RequestParam UUID warehouseFinishedBoxId) {
        return inspections.listForBox(warehouseFinishedBoxId);
    }
}
