package com.factoryerp.quality.catalog;

import java.util.List;

/** Immutable description of one of the factory's separate Quality forms. */
public record QualityFormDefinition(
        QualityFormType type,
        String displayName,
        int observationSlots,
        boolean timeSeries,
        boolean repeatingRows,
        boolean jobCardRequired,
        List<QualityFieldDefinition> headerFields,
        List<QualityFieldDefinition> parameters
) {
    /** Backward-compatible constructor for forms without variable repeated rows. */
    public QualityFormDefinition(
            QualityFormType type,
            String displayName,
            int observationSlots,
            boolean timeSeries,
            boolean jobCardRequired,
            List<QualityFieldDefinition> headerFields,
            List<QualityFieldDefinition> parameters
    ) {
        this(type, displayName, observationSlots, timeSeries, false,
                jobCardRequired, headerFields, parameters);
    }

    public QualityFormDefinition {
        if (type == null) throw new IllegalArgumentException("Form type is required.");
        if (displayName == null || displayName.isBlank()) throw new IllegalArgumentException("Display name is required.");
        if (observationSlots < 0) throw new IllegalArgumentException("Observation slot count cannot be negative.");
        headerFields = List.copyOf(headerFields);
        parameters = List.copyOf(parameters);
    }
}
