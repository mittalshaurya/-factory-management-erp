package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.Item;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ItemRepository extends JpaRepository<Item, UUID> {
    Optional<Item> findByCodeIgnoreCase(String code);
    List<Item> findAllByOrderByCodeAsc();
    long countByBaseUnit_IdAndActiveTrue(UUID unitId);
}
