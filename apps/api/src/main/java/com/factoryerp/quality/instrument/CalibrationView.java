package com.factoryerp.quality.instrument;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record CalibrationView(
        UUID id,
        String certificateNumber,
        LocalDate calibrationDate,
        LocalDate dueDate,
        LocalDate reviewDate,
        UUID reviewedByAccountId,
        String reviewedByUsername,
        Instant createdAt
) { }
