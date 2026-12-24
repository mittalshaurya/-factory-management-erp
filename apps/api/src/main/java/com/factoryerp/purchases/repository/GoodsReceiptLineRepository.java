package com.factoryerp.purchases.repository;
import com.factoryerp.purchases.domain.GoodsReceiptLine;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;
public interface GoodsReceiptLineRepository extends JpaRepository<GoodsReceiptLine,UUID> {
 @Query("""
        select line.purchaseOrderLine.id as lineId, sum(line.receivedQuantity) as totalReceived
        from GoodsReceiptLine line
        where line.purchaseOrderLine.purchaseOrder.id = :purchaseOrderId
        group by line.purchaseOrderLine.id
        """)
 List<ReceivedQuantitySummary> summarizeByPurchaseOrderId(@Param("purchaseOrderId") UUID purchaseOrderId);
 @Query("""
        select coalesce(sum(line.receivedQuantity), 0)
        from GoodsReceiptLine line
        where line.purchaseOrderLine.id = :purchaseOrderLineId
        """)
 BigDecimal totalReceivedForLine(@Param("purchaseOrderLineId") UUID purchaseOrderLineId);
 interface ReceivedQuantitySummary { UUID getLineId(); BigDecimal getTotalReceived(); }
}
