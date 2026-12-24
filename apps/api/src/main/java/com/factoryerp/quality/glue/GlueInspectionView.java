package com.factoryerp.quality.glue;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record GlueInspectionView(
        UUID id,
        LocalDate reportDate,
        UUID preparedByAccountId,
        String authorisedByLabel,
        Instant createdAt,
        List<GlueInspectionEntryView> entries
) { }
