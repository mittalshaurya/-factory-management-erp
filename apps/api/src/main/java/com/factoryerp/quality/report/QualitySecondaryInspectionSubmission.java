package com.factoryerp.quality.report;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.Map;

public record QualitySecondaryInspectionSubmission(
        @NotNull Map<String, Object> reportDetails,
        @NotNull QualitySecondaryDecision inspectorDecision,
        @NotBlank String decisionReason
) { }
