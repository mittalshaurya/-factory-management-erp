package com.factoryerp.maintenance.persistence;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface MaintenancePreventiveInspectionRepository
        extends JpaRepository<MaintenancePreventiveInspection, UUID> {
    List<MaintenancePreventiveInspection> findTop100ByMachineIdOrderByPerformedAtDescIdDesc(UUID machineId);
    List<MaintenancePreventiveInspection> findTop100ByScheduleIdOrderByPerformedAtDescIdDesc(UUID scheduleId);
    java.util.Optional<MaintenancePreventiveInspection> findTopByScheduleIdOrderByPerformedAtDescIdDesc(UUID scheduleId);
}
