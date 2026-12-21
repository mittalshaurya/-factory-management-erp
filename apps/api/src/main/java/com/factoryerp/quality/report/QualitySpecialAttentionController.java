package com.factoryerp.quality.report;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/quality/special-attention")
public class QualitySpecialAttentionController {
    private final QualityReportService reports;

    public QualitySpecialAttentionController(QualityReportService reports) {
        this.reports = reports;
    }

    @GetMapping
    @PreAuthorize("hasAnyAuthority('quality:report', 'quality:special-attention:review')")
    public List<QualitySpecialAttentionView> list(@RequestParam(required = false) String status) {
        return reports.listSpecialAttention(status);
    }

    @GetMapping("/monthly")
    @PreAuthorize("hasAuthority('quality:special-attention:review')")
    public QualitySpecialAttentionMonthlySummary monthly(
            @RequestParam int year, @RequestParam int month) {
        return reports.monthlySpecialAttention(year, month);
    }
}
