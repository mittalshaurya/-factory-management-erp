package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStockReel;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface WarehouseStockReelRepository extends JpaRepository<WarehouseStockReel, UUID> {
    List<WarehouseStockReel> findAllByInward_IdOrderByCreatedAtAsc(UUID inwardId);
    List<WarehouseStockReel> findAllByInward_StatusOrderByCreatedAtAsc(String inwardStatus);
    List<WarehouseStockReel> findAllByItem_IdAndInward_StatusOrderByCreatedAtAsc(UUID itemId, String inwardStatus);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from WarehouseStockReel r join fetch r.item join fetch r.inward where r.id = :id")
    Optional<WarehouseStockReel> findByIdForUpdate(@Param("id") UUID id);
}
