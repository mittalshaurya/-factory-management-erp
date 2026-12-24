package com.factoryerp.quality.glue;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record GlueInspectionEntryInput(
        @NotNull @Min(1) @Max(12) Integer rowNumber,
        @NotBlank @Size(max = 40) String timeLabel,
        String starchValue,
        String casticValue,
        String borexValue,
        String waterValue,
        String tankViscosity,
        String jelPointValue,
        String tankTemperature,
        String corrugationViscosity,
        String panelTemperature,
        String itemName,
        String productionValue
) { }
