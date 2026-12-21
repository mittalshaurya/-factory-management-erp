package com.factoryerp.quality.report;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record QualitySpecialAttentionView(
        UUID caseId,
        UUID reportId,
        String jobCardReference,
        LocalDate reportDate,
        String formType,
        Instant flaggedAt,
        String flaggedReason,
        BigDecimal affectedQuantity,
        String holdScope,
        String status,
        String outcomeReason
) { }
