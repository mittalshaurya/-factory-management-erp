package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;

import java.time.Instant;
import java.util.UUID;

public record QualityCustomerReturnInspectionView(
        UUID id,
        UUID warehouseCustomerReturnReceiptId,
        UUID salesCustomerReturnId,
        UUID originalFinishedBoxId,
        String originalBoxCode,
        UUID itemId,
        String itemCode,
        String itemName,
        CustomerReturnQualityDisposition disposition,
        String inspectionNotes,
        UUID inspectorAccountId,
        Instant inspectedAt
) {}
