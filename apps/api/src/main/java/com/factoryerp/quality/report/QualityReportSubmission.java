package com.factoryerp.quality.report;

import com.factoryerp.quality.catalog.QualityFormType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.List;

public record QualityReportSubmission(
        @NotNull QualityFormType formType,
        @NotNull LocalDate reportDate,
        @NotBlank @Size(max = 100) String jobCardReference,
        @Size(max = 200) String jobName,
        @Size(max = 100) String batchReference,
        @Size(max = 40) String shiftLabel,
        @Size(max = 40) String reportTime,
        @Size(max = 2000) String remarks,
        @NotEmpty @Valid List<QualityObservationInput> observations
) { }
