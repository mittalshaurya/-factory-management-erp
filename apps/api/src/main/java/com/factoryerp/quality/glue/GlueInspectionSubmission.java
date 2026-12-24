package com.factoryerp.quality.glue;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.List;

public record GlueInspectionSubmission(
        @NotNull LocalDate reportDate,
        @Size(max = 150) String authorisedByLabel,
        @NotEmpty @Valid List<GlueInspectionEntryInput> entries
) { }
