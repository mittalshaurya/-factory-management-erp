package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ItemRepository extends JpaRepository<Item, UUID> {
    Optional<Item> findByCodeIgnoreCase(String code);
    List<Item> findAllByOrderByCodeAsc();
    List<Item> findAllByItemTypeAndActiveTrue(ItemType itemType);
    long countByBaseUnit_IdAndActiveTrue(UUID unitId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select item from Item item where item.id = :id")
    Optional<Item> findByIdForUpdate(@Param("id") UUID id);
}
