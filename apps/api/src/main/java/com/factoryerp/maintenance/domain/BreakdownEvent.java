package com.factoryerp.maintenance.domain;

import java.time.Instant;
import java.util.Objects;

public record BreakdownEvent(
        BreakdownEventType type,
        String actorReference,
        Instant occurredAt,
        String note
) {
    public BreakdownEvent {
        Objects.requireNonNull(type, "type is required");
        actorReference = requireText(actorReference, "actorReference");
        Objects.requireNonNull(occurredAt, "occurredAt is required");
        note = note == null ? "" : note.strip();
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }
}
