package com.factoryerp.quality.report;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record QualityReportView(
        UUID id,
        String formType,
        LocalDate reportDate,
        String jobCardReference,
        String jobName,
        String batchReference,
        String shiftLabel,
        String reportTime,
        String remarks,
        UUID inspectorAccountId,
        String status,
        Instant submittedAt,
        List<QualityObservationView> observations
) { }
