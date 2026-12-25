package com.factoryerp.dispatch.persistence;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface DispatchShipmentRepository extends JpaRepository<DispatchShipment, UUID> {
    Optional<DispatchShipment> findByDispatchReference(String dispatchReference);
    List<DispatchShipment> findAllByOrderByCreatedAtDesc();

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from DispatchShipment s where s.id = :id")
    Optional<DispatchShipment> findByIdForUpdate(@Param("id") UUID id);

    List<DispatchShipment> findAllByStatusAndWarehouseAllocationReferenceIsNullOrderByCreatedAtDesc(DispatchShipment.Status status);
}
