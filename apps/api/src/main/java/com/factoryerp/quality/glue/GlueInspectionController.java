package com.factoryerp.quality.glue;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/quality/glue-inspections")
public class GlueInspectionController {
    private final GlueInspectionService inspections;

    public GlueInspectionController(GlueInspectionService inspections) {
        this.inspections = inspections;
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:report')")
    public ResponseEntity<GlueInspectionView> submit(
            @Valid @RequestBody GlueInspectionSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(inspections.submit(submission, principal.getAccountId()));
    }

    @GetMapping
    @PreAuthorize("hasAuthority('quality:read')")
    public List<GlueInspectionView> list(@RequestParam(required = false) LocalDate reportDate) {
        return inspections.list(reportDate);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public GlueInspectionView get(@PathVariable UUID id) {
        return inspections.get(id);
    }
}
