package com.factoryerp.quality.report;

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

public record QualitySecondaryInspectionView(
        UUID id,
        UUID caseId,
        UUID inspectorAccountId,
        Instant inspectedAt,
        Map<String, Object> reportDetails,
        String inspectorDecision,
        String decisionReason
) { }
