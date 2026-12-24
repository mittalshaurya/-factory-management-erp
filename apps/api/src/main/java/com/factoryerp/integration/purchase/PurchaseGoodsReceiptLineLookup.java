package com.factoryerp.integration.purchase;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/**
 * Read-only integration port exposing the authoritative Purchase goods-receipt
 * line facts needed by Warehouse before recording a physical inward.
 */
public interface PurchaseGoodsReceiptLineLookup {
    Optional<GoodsReceiptLineReference> findLine(UUID goodsReceiptLineId);

    record GoodsReceiptLineReference(
            UUID goodsReceiptId,
            UUID itemId,
            UUID unitId,
            BigDecimal receivedQuantity) {}
}
