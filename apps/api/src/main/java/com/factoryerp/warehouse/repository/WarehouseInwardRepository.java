package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseInward;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface WarehouseInwardRepository extends JpaRepository<WarehouseInward, UUID> {
    List<WarehouseInward> findAllByOrderByRecordedAtDesc();
    boolean existsByGoodsReceiptLineId(UUID goodsReceiptLineId);
}
