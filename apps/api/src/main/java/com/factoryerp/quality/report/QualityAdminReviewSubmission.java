package com.factoryerp.quality.report;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.UUID;

public record QualityAdminReviewSubmission(
        @NotNull UUID secondaryInspectionId,
        @NotNull QualityAdminReviewAction action,
        @NotBlank String reason
) { }
