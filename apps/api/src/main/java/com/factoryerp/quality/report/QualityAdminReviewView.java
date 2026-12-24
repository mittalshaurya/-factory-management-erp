package com.factoryerp.quality.report;

import java.time.Instant;
import java.util.UUID;

public record QualityAdminReviewView(
        UUID id,
        UUID caseId,
        UUID adminAccountId,
        UUID secondaryInspectionId,
        String action,
        String reason,
        String previousStatus,
        String resultingStatus,
        Instant reviewedAt
) { }
