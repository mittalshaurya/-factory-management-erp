package com.factoryerp.purchases.integration;

import com.factoryerp.integration.purchase.PurchaseGoodsReceiptLineLookup;
import com.factoryerp.purchases.repository.GoodsReceiptLineRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Adapts Purchase-owned goods-receipt data to the cross-module lookup port. */
@Service
public class PurchaseGoodsReceiptLineLookupAdapter implements PurchaseGoodsReceiptLineLookup {
    private final GoodsReceiptLineRepository lines;

    public PurchaseGoodsReceiptLineLookupAdapter(GoodsReceiptLineRepository lines) {
        this.lines = lines;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<GoodsReceiptLineReference> findLine(UUID goodsReceiptLineId) {
        return lines.findById(goodsReceiptLineId).map(line -> {
            var purchaseOrderLine = line.getPurchaseOrderLine();
            var item = purchaseOrderLine.getItem();
            return new GoodsReceiptLineReference(
                    line.getGoodsReceipt().getId(),
                    item == null ? null : item.getId(),
                    purchaseOrderLine.getUnit().getId(),
                    line.getReceivedQuantity());
        });
    }
}
