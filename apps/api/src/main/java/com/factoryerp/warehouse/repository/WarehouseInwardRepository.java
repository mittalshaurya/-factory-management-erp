package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseInward;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import java.util.List;
import java.util.UUID;

public interface WarehouseInwardRepository extends JpaRepository<WarehouseInward, UUID> {
    List<WarehouseInward> findAllByOrderByRecordedAtDesc();
    List<WarehouseInward> findAllByStatusOrderByRecordedAtDesc(String status);
    boolean existsByGoodsReceiptLineId(UUID goodsReceiptLineId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select i from WarehouseInward i join fetch i.item join fetch i.checkedUnit where i.id = :id")
    Optional<WarehouseInward> findByIdForUpdate(@Param("id") UUID id);
}
