package com.factoryerp.quality.report;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.ResponseEntity;

import java.util.UUID;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/quality/reports")
public class QualityReportController {
    private final QualityReportService reports;

    public QualityReportController(QualityReportService reports) {
        this.reports = reports;
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:report')")
    public ResponseEntity<QualityReportView> submit(
            @Valid @RequestBody QualityReportSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        if (principal == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reports.submit(submission, principal.getAccountId()));
    }

    @GetMapping
    @PreAuthorize("hasAuthority('quality:read')")
    public List<QualityReportView> list(
            @RequestParam(required = false) LocalDate reportDate,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String jobCardReference) {
        return reports.list(reportDate, status, jobCardReference);
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityReportView get(@PathVariable UUID id) {
        return reports.get(id);
    }
}
