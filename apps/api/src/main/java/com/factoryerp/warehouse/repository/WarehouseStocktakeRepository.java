package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStocktake;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.UUID;

public interface WarehouseStocktakeRepository extends JpaRepository<WarehouseStocktake, UUID> {}
