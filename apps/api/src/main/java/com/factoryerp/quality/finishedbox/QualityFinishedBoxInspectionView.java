package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.quality.FinishedBoxQualityDisposition;

import java.time.Instant;
import java.util.UUID;

public record QualityFinishedBoxInspectionView(
        UUID id,
        UUID warehouseFinishedBoxId,
        String boxCode,
        UUID warehouseBatchId,
        String batchReference,
        String productionJobCardReference,
        UUID itemId,
        String itemCode,
        String itemName,
        UUID warehouseLocationId,
        String locationCode,
        FinishedBoxQualityDisposition disposition,
        String inspectionNotes,
        UUID inspectorAccountId,
        Instant inspectedAt
) {}
