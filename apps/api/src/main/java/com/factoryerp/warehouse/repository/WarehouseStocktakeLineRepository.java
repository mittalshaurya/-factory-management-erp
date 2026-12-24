package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStocktakeLine;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface WarehouseStocktakeLineRepository extends JpaRepository<WarehouseStocktakeLine, UUID> {
    List<WarehouseStocktakeLine> findAllByStocktake_IdOrderByIdAsc(UUID stocktakeId);
    boolean existsByStocktake_Id(UUID stocktakeId);
}
