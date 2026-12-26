package com.factoryerp.maintenance.persistence;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MaintenancePreventiveScheduleRepository
        extends JpaRepository<MaintenancePreventiveSchedule, UUID> {
    List<MaintenancePreventiveSchedule> findAllByMachineIdOrderByNextDueDateAsc(UUID machineId);
    List<MaintenancePreventiveSchedule> findAllByMachineIdAndActiveTrueOrderByNextDueDateAsc(UUID machineId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select schedule from MaintenancePreventiveSchedule schedule where schedule.id = :id")
    Optional<MaintenancePreventiveSchedule> findByIdForUpdate(@Param("id") UUID id);
}
