package com.factoryerp.purchases.repository;
import com.factoryerp.purchases.domain.GoodsReceipt;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
public interface GoodsReceiptRepository extends JpaRepository<GoodsReceipt,UUID> {
 List<GoodsReceipt> findAllByPurchaseOrder_IdOrderByReceiptDateDescCreatedAtDesc(UUID purchaseOrderId);
 List<GoodsReceipt> findAllByOrderByReceiptDateDescCreatedAtDesc();
}
