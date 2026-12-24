package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStocktake;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface WarehouseStocktakeRepository extends JpaRepository<WarehouseStocktake, UUID> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select stocktake from WarehouseStocktake stocktake where stocktake.id = :id")
    Optional<WarehouseStocktake> findByIdForUpdate(@Param("id") UUID id);
    List<WarehouseStocktake> findAllByOrderByCountedAtDesc();
}
