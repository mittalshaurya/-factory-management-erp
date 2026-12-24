package com.factoryerp.dispatch.persistence;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface DispatchTransporterUpdateRepository extends JpaRepository<DispatchTransporterUpdate, UUID> {
    List<DispatchTransporterUpdate> findAllByShipment_IdOrderByRecordedAtDesc(UUID shipmentId);
}
