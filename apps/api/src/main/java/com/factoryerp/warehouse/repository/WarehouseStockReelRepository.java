package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStockReel;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.UUID;

public interface WarehouseStockReelRepository extends JpaRepository<WarehouseStockReel, UUID> {}
