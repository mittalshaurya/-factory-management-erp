package com.factoryerp.quality.inward;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.UUID;

public record QualityInwardInspectionSubmission(
        @NotNull UUID warehouseInwardId,
        @NotNull QualityInwardDisposition disposition,
        @NotNull @DecimalMin("0.0") @Digits(integer = 14, fraction = 6) BigDecimal acceptedQuantity,
        @NotBlank @Size(max = 5000) String inspectionNotes) {}
