package com.factoryerp.maintenance.persistence;

import com.factoryerp.maintenance.domain.BreakdownStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface MaintenanceBreakdownRepository extends JpaRepository<MaintenanceBreakdownRecord, UUID> {
    List<MaintenanceBreakdownRecord> findTop200ByOrderByReportedAtDesc();
    List<MaintenanceBreakdownRecord> findTop200ByStatusOrderByReportedAtDesc(BreakdownStatus status);
    List<MaintenanceBreakdownRecord> findTop200ByMachineReferenceOrderByReportedAtDesc(String machineReference);
    List<MaintenanceBreakdownRecord> findTop200ByStatusAndMachineReferenceOrderByReportedAtDesc(BreakdownStatus status, String machineReference);
}
