package com.factoryerp.purchases.repository;
import com.factoryerp.purchases.domain.PurchaseOrder;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
public interface PurchaseOrderRepository extends JpaRepository<PurchaseOrder,UUID> {
 List<PurchaseOrder> findAllByOrderByOrderDateDescCreatedAtDesc();
}
