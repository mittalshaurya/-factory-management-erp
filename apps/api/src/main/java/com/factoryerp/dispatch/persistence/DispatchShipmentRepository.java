package com.factoryerp.dispatch.persistence;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface DispatchShipmentRepository extends JpaRepository<DispatchShipment, UUID> {
    Optional<DispatchShipment> findByDispatchReference(String dispatchReference);
    List<DispatchShipment> findAllByOrderByCreatedAtDesc();
}
