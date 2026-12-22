package com.factoryerp.quality.sourceforms;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.Map;

public record QualityPdiSubmission(
        @NotNull LocalDate reportDate,
        @Size(max = 200) String customerName,
        @Size(max = 200) String productName,
        LocalDate productionDate,
        LocalDate dispatchDate,
        @Size(max = 100) String invoiceNumber,
        @Size(max = 100) String truckNumber,
        Map<String, Object> boxChecks,
        Map<String, Object> vehicleChecks,
        Map<String, Object> defectCounts
) { }
