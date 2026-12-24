package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.ItemUnitConversion;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ItemUnitConversionRepository extends JpaRepository<ItemUnitConversion, UUID> {
    List<ItemUnitConversion> findAllByItem_IdOrderByUnit_CodeAsc(UUID itemId);
    Optional<ItemUnitConversion> findByItem_IdAndBaseUnitTrue(UUID itemId);
    boolean existsByItem_IdAndUnit_Id(UUID itemId, UUID unitId);
    long countByUnit_IdAndItem_ActiveTrue(UUID unitId);
}
