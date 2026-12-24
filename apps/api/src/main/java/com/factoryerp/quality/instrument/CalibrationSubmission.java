package com.factoryerp.quality.instrument;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record CalibrationSubmission(
        @NotBlank @Size(max = 120) String certificateNumber,
        @NotNull LocalDate calibrationDate,
        @NotNull LocalDate dueDate,
        LocalDate reviewDate
) { }
