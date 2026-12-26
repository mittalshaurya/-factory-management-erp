package com.factoryerp.maintenance.persistence;

import com.factoryerp.employee.domain.Employee;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "maintenance_breakdowns")
public class MaintenanceBreakdownRecord {
    @Id
    private UUID id;

    @Column(name = "machine_reference", nullable = false, length = 120)
    private String machineReference;

    @Column(name = "machine_id")
    private UUID machineId;

    @Column(name = "problem_description", nullable = false, length = 2000)
    private String problemDescription;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reported_by_account_id", nullable = false)
    private UserAccount reportedBy;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "assigned_technician_employee_id")
    private Employee assignedTechnician;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private BreakdownStatus status = BreakdownStatus.REPORTED;

    @Column(name = "reported_at", nullable = false, updatable = false)
    private Instant reportedAt;

    @Column(name = "repair_started_at")
    private Instant repairStartedAt;

    @Column(name = "closed_at")
    private Instant closedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Version
    private long version;

    @OneToMany(mappedBy = "breakdown", cascade = CascadeType.ALL)
    @OrderBy("occurredAt ASC, id ASC")
    private List<MaintenanceBreakdownEvent> events = new ArrayList<>();

    protected MaintenanceBreakdownRecord() {}

    public MaintenanceBreakdownRecord(String machineReference, String problemDescription,
                                      UserAccount reportedBy, Instant reportedAt) {
        this(machineReference, null, problemDescription, reportedBy, reportedAt);
    }

    public MaintenanceBreakdownRecord(String machineReference, UUID machineId, String problemDescription,
                                      UserAccount reportedBy, Instant reportedAt) {
        this.id = UUID.randomUUID();
        this.machineReference = requireText(machineReference, "machineReference");
        this.machineId = machineId;
        this.problemDescription = requireText(problemDescription, "problemDescription");
        this.reportedBy = reportedBy;
        this.reportedAt = reportedAt;
    }

    public void addEvent(MaintenanceBreakdownEvent event) {
        events.add(event);
    }

    public void assign(Employee technician) {
        if (status != BreakdownStatus.REPORTED) {
            throw new IllegalStateException("A technician can only be assigned once before repair starts");
        }
        assignedTechnician = technician;
        status = BreakdownStatus.ASSIGNED;
    }

    public void startRepair(UUID actingEmployeeId, Instant at) {
        requireStatus(BreakdownStatus.ASSIGNED);
        requireAssignedTechnician(actingEmployeeId);
        repairStartedAt = at;
        status = BreakdownStatus.IN_PROGRESS;
    }

    public void recordMachineTest(UUID actingEmployeeId, boolean operational, Instant at) {
        requireStatus(BreakdownStatus.IN_PROGRESS);
        requireAssignedTechnician(actingEmployeeId);
        if (at.isBefore(repairStartedAt)) {
            throw new IllegalArgumentException("Machine test cannot precede repair start");
        }
        if (operational) {
            closedAt = at;
            status = BreakdownStatus.CLOSED;
        }
    }

    private void requireStatus(BreakdownStatus expected) {
        if (status != expected) {
            throw new IllegalStateException("Action is not allowed while breakdown is " + status);
        }
    }

    private void requireAssignedTechnician(UUID actorId) {
        if (assignedTechnician == null || !assignedTechnician.getId().equals(actorId)) {
            throw new IllegalStateException("Only the assigned technician may perform this action");
        }
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(field + " is required");
        return value.strip();
    }

    public UUID getId() { return id; }
    public String getMachineReference() { return machineReference; }
    public UUID getMachineId() { return machineId; }
    public String getProblemDescription() { return problemDescription; }
    public UserAccount getReportedBy() { return reportedBy; }
    public Employee getAssignedTechnician() { return assignedTechnician; }
    public BreakdownStatus getStatus() { return status; }
    public Instant getReportedAt() { return reportedAt; }
    public Instant getRepairStartedAt() { return repairStartedAt; }
    public Instant getClosedAt() { return closedAt; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
    public long getVersion() { return version; }
    public List<MaintenanceBreakdownEvent> getEvents() { return List.copyOf(events); }
}
