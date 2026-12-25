package com.factoryerp.integration.quality;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/**
 * Quality-to-Warehouse contract. Quality owns the inspection decision;
 * Warehouse owns inward state and the immutable stock ledger.
 */
public interface QualityInwardDispositionPort {
    Optional<PendingInwardReference> findPendingInward(UUID inwardId);

    void applyDisposition(UUID inwardId, UUID decisionId, String disposition,
                          BigDecimal acceptedQuantity, UUID inspectorAccountId);

    record PendingInwardReference(UUID inwardId, UUID goodsReceiptLineId, UUID itemId,
                                  String itemCode, String itemName, BigDecimal checkedQuantity,
                                  UUID checkedUnitId, String checkedUnitCode) {}
}
