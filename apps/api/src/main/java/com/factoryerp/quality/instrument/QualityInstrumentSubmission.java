package com.factoryerp.quality.instrument;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record QualityInstrumentSubmission(
        @NotBlank @Size(max = 160) String instrumentName,
        @Size(max = 160) String manufacturer,
        @Size(max = 200) String instrumentLocation
) { }
