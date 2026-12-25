package com.factoryerp.quality.inward;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/quality/inward-inspections")
public class QualityInwardInspectionController {
    private final QualityInwardInspectionService inspections;

    public QualityInwardInspectionController(QualityInwardInspectionService inspections) {
        this.inspections = inspections;
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:inward:inspect')")
    public ResponseEntity<QualityInwardInspectionView> record(
            @Valid @RequestBody QualityInwardInspectionSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(inspections.record(submission, principal.getAccountId()));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityInwardInspectionView get(@PathVariable UUID id) {
        return inspections.get(id);
    }
}
