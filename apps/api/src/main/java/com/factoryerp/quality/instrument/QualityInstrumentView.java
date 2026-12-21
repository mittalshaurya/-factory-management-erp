package com.factoryerp.quality.instrument;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record QualityInstrumentView(
        UUID id,
        String instrumentName,
        String manufacturer,
        String instrumentLocation,
        boolean active,
        Instant createdAt,
        List<CalibrationView> calibrations
) { }
