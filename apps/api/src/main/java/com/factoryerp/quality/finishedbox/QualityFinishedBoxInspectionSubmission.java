package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record QualityFinishedBoxInspectionSubmission(
        @NotBlank @Size(max = 120) String idempotencyKey,
        @NotNull UUID warehouseFinishedBoxId,
        @NotNull FinishedBoxQualityDisposition disposition,
        @NotBlank @Size(max = 2000) String inspectionNotes
) {}
