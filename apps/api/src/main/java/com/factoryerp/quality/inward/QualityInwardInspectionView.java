package com.factoryerp.quality.inward;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record QualityInwardInspectionView(
        UUID id,
        UUID warehouseInwardId,
        UUID goodsReceiptLineId,
        UUID itemId,
        String itemCode,
        String itemName,
        BigDecimal checkedQuantity,
        UUID checkedUnitId,
        String checkedUnitCode,
        QualityInwardDisposition disposition,
        BigDecimal acceptedQuantity,
        String inspectionNotes,
        UUID inspectorAccountId,
        Instant inspectedAt) {}
