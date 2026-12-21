package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.StorageLocation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface StorageLocationRepository extends JpaRepository<StorageLocation, UUID> {
    Optional<StorageLocation> findByCodeIgnoreCase(String code);
    List<StorageLocation> findAllByOrderByCodeAsc();
    long countByParent_IdAndActiveTrue(UUID parentId);
}
