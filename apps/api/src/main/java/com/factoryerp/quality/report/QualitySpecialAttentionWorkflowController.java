package com.factoryerp.quality.report;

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
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/quality/special-attention/{caseId}")
public class QualitySpecialAttentionWorkflowController {
    private final QualityReportService reports;

    public QualitySpecialAttentionWorkflowController(QualityReportService reports) {
        this.reports = reports;
    }

    @GetMapping("/secondary-inspections/latest")
    @PreAuthorize("hasAuthority('quality:special-attention:review')")
    public QualitySecondaryInspectionView latestSecondaryInspection(@PathVariable UUID caseId) {
        return reports.latestSecondaryInspection(caseId);
    }

    @PostMapping("/secondary-inspections")
    @PreAuthorize("hasAuthority('quality:report')")
    public ResponseEntity<QualitySecondaryInspectionView> recordSecondaryInspection(
            @PathVariable UUID caseId,
            @Valid @RequestBody QualitySecondaryInspectionSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reports.recordSecondaryInspection(caseId, submission, principal.getAccountId()));
    }

    @PostMapping("/admin-reviews")
    @PreAuthorize("hasAuthority('quality:special-attention:review')")
    public ResponseEntity<QualityAdminReviewView> recordAdminReview(
            @PathVariable UUID caseId,
            @Valid @RequestBody QualityAdminReviewSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reports.recordAdminReview(caseId, submission, principal.getAccountId()));
    }
}
