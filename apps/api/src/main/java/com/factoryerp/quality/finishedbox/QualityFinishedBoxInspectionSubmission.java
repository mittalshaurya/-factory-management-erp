package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record QualityFinishedBoxInspectionSubmission(
        @NotNull UUID warehouseFinishedBoxId,
        @NotNull FinishedBoxQualityDisposition disposition,
        @NotBlank @Size(max = 2000) String inspectionNotes
) {}
