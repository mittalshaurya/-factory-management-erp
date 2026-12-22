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
        @Size(max = 20) Map<String, Object> boxChecks,
        @Size(max = 20) Map<String, Object> vehicleChecks,
        @Size(max = 3) Map<String, Object> defectCounts
) { }
