package com.factoryerp.quality.report;

import java.math.BigDecimal;
import java.time.Instant;

public record QualityObservationView(
        String parameterCode,
        String parameterLabel,
        int observationSlot,
        String valueText,
        BigDecimal valueNumeric,
        String sourceSpecification,
        String testMethod,
        String deviationStatus,
        String deviationNote,
        Instant observedAt
) { }
