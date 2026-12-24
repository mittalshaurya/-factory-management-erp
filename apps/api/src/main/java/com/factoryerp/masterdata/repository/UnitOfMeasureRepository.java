package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.UnitOfMeasure;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UnitOfMeasureRepository extends JpaRepository<UnitOfMeasure, UUID> {
    Optional<UnitOfMeasure> findByCodeIgnoreCase(String code);
    List<UnitOfMeasure> findAllByOrderByCodeAsc();
}
