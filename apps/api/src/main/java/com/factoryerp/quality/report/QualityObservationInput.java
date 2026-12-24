package com.factoryerp.quality.report;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.Instant;

public record QualityObservationInput(
        @NotBlank @Size(max = 100) String parameterCode,
        @NotNull @Min(1) @Max(5) Integer observationSlot,
        String valueText,
        BigDecimal valueNumeric,
        QualityDeviationStatus deviationStatus,
        String deviationNote,
        Instant observedAt
) { }
