package com.factoryerp.quality.sourceforms;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;

public record QualityPdiView(
        UUID id, String customerName, String productName,
        LocalDate productionDate, LocalDate dispatchDate, String invoiceNumber,
        String truckNumber, String checkerUsername, Map<String, Object> boxChecks, Map<String, Object> vehicleChecks,
        Map<String, Object> defectCounts, UUID checkerAccountId, Instant createdAt
) { }
