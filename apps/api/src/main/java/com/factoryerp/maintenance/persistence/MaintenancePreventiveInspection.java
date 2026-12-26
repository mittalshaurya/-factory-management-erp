package com.factoryerp.maintenance.persistence;

import com.factoryerp.maintenance.domain.PreventiveInspectionResult;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "maintenance_preventive_inspections")
public class MaintenancePreventiveInspection {
    @Id
    private UUID id;

    @Column(name = "schedule_id", nullable = false, updatable = false)
    private UUID scheduleId;

    @Column(name = "machine_id", nullable = false, updatable = false)
    private UUID machineId;

    @Column(name = "due_date_snapshot", nullable = false, updatable = false)
    private LocalDate dueDateSnapshot;

    @Column(name = "performed_by_account_id", nullable = false, updatable = false)
    private UUID performedByAccountId;

    @Column(name = "performed_at", nullable = false, updatable = false)
    private Instant performedAt;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 8, updatable = false)
    private PreventiveInspectionResult result;

    @Column(columnDefinition = "text", updatable = false)
    private String notes;

    protected MaintenancePreventiveInspection() {}

    public MaintenancePreventiveInspection(UUID scheduleId, UUID machineId, LocalDate dueDateSnapshot,
                                           UUID performedByAccountId, Instant performedAt,
                                           PreventiveInspectionResult result, String notes) {
        this.id = UUID.randomUUID();
        this.scheduleId = scheduleId;
        this.machineId = machineId;
        this.dueDateSnapshot = dueDateSnapshot;
        this.performedByAccountId = performedByAccountId;
        this.performedAt = performedAt;
        this.result = result;
        this.notes = notes;
    }

    public UUID getId() { return id; }
    public UUID getScheduleId() { return scheduleId; }
    public UUID getMachineId() { return machineId; }
    public LocalDate getDueDateSnapshot() { return dueDateSnapshot; }
    public UUID getPerformedByAccountId() { return performedByAccountId; }
    public Instant getPerformedAt() { return performedAt; }
    public PreventiveInspectionResult getResult() { return result; }
    public String getNotes() { return notes; }
}
