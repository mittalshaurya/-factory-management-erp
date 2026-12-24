package com.factoryerp.quality.sourceforms;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record IncomingKraftPaperReelInput(
        @NotNull @Min(1) @Max(200) Integer rowNumber,
        @Size(max = 80) String reelNumber,
        @Size(max = 40) String sizeInch,
        @Size(max = 40) String weightKg,
        @Size(max = 40) String actualGsm,
        @Size(max = 40) String actualBf
) { }
