package com.factoryerp.quality.finishedbox;

import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort.CustomerReturnQualityDisposition;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record QualityCustomerReturnInspectionSubmission(
        @NotBlank @Size(max = 120) String idempotencyKey,
        @NotNull UUID warehouseCustomerReturnReceiptId,
        @NotNull CustomerReturnQualityDisposition disposition,
        @NotBlank @Size(max = 2000) String inspectionNotes
) {}
