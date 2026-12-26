package com.factoryerp.maintenance.attachment;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MaintenanceMachineAttachmentRepository
        extends JpaRepository<MaintenanceMachineAttachment, UUID> {
    List<MaintenanceMachineAttachment> findAllByMachineIdAndArchivedAtIsNullOrderByUploadedAtDescIdDesc(UUID machineId);
    Optional<MaintenanceMachineAttachment> findByIdAndMachineIdAndArchivedAtIsNull(UUID id, UUID machineId);
}
