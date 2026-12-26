package com.factoryerp.maintenance.persistence;

import com.factoryerp.maintenance.domain.BreakdownStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.UUID;

public interface MaintenanceBreakdownRepository extends JpaRepository<MaintenanceBreakdownRecord, UUID> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select b from MaintenanceBreakdownRecord b where b.id = :id")
    java.util.Optional<MaintenanceBreakdownRecord> findByIdForUpdate(@Param("id") UUID id);

    List<MaintenanceBreakdownRecord> findTop200ByOrderByReportedAtDesc();
    List<MaintenanceBreakdownRecord> findTop100ByMachineIdOrderByReportedAtDesc(UUID machineId);
    List<MaintenanceBreakdownRecord> findTop100ByMachineReferenceIgnoreCaseOrderByReportedAtDesc(String machineReference);
    List<MaintenanceBreakdownRecord> findTop200ByStatusOrderByReportedAtDesc(BreakdownStatus status);
    List<MaintenanceBreakdownRecord> findTop200ByMachineReferenceOrderByReportedAtDesc(String machineReference);
    List<MaintenanceBreakdownRecord> findTop200ByStatusAndMachineReferenceOrderByReportedAtDesc(BreakdownStatus status, String machineReference);
}
