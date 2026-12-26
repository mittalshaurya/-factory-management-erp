package com.factoryerp.maintenance.persistence;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "maintenance_preventive_schedules")
public class MaintenancePreventiveSchedule {
    @Id
    private UUID id;

    @Column(name = "machine_id", nullable = false, updatable = false)
    private UUID machineId;

    @Column(nullable = false, length = 180)
    private String title;

    @Column(columnDefinition = "text")
    private String instructions;

    @Column(name = "interval_days", nullable = false)
    private int intervalDays;

    @Column(name = "next_due_date", nullable = false)
    private LocalDate nextDueDate;

    @Column(nullable = false)
    private boolean active = true;

    @Column(name = "created_by_account_id", nullable = false, updatable = false)
    private UUID createdByAccountId;

    @Column(name = "updated_by_account_id", nullable = false)
    private UUID updatedByAccountId;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Version
    private long version;

    protected MaintenancePreventiveSchedule() {}

    public MaintenancePreventiveSchedule(UUID machineId, String title, String instructions,
                                         int intervalDays, LocalDate nextDueDate, UUID actorId) {
        this.id = UUID.randomUUID();
        this.machineId = machineId;
        this.createdByAccountId = actorId;
        this.updatedByAccountId = actorId;
        update(title, instructions, intervalDays, nextDueDate, true, actorId);
    }

    public void update(String title, String instructions, int intervalDays,
                       LocalDate nextDueDate, boolean active, UUID actorId) {
        this.title = title;
        this.instructions = instructions;
        this.intervalDays = intervalDays;
        this.nextDueDate = nextDueDate;
        this.active = active;
        this.updatedByAccountId = actorId;
    }

    public void advanceAfterPassingInspection(LocalDate inspectedOn, UUID actorId) {
        this.nextDueDate = inspectedOn.plusDays(intervalDays);
        this.updatedByAccountId = actorId;
    }

    public UUID getId() { return id; }
    public UUID getMachineId() { return machineId; }
    public String getTitle() { return title; }
    public String getInstructions() { return instructions; }
    public int getIntervalDays() { return intervalDays; }
    public LocalDate getNextDueDate() { return nextDueDate; }
    public boolean isActive() { return active; }
    public UUID getCreatedByAccountId() { return createdByAccountId; }
    public UUID getUpdatedByAccountId() { return updatedByAccountId; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
