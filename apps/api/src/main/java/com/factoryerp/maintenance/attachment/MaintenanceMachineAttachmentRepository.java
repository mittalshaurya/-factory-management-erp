package com.factoryerp.maintenance.attachment;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MaintenanceMachineAttachmentRepository
        extends JpaRepository<MaintenanceMachineAttachment, UUID> {
    List<MaintenanceMachineAttachment> findAllByMachineIdAndArchivedAtIsNullOrderByUploadedAtDescIdDesc(UUID machineId);

    Optional<MaintenanceMachineAttachment> findByIdAndMachineIdAndArchivedAtIsNull(UUID id, UUID machineId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from MaintenanceMachineAttachment a where a.id = :id")
    Optional<MaintenanceMachineAttachment> findByIdForUpdate(@Param("id") UUID id);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from MaintenanceMachineAttachment a where a.id = :id and a.machineId = :machineId and a.archivedAt is null")
    Optional<MaintenanceMachineAttachment> findActiveByIdAndMachineIdForUpdate(
            @Param("id") UUID id, @Param("machineId") UUID machineId);
}
