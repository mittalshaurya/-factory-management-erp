package com.factoryerp.maintenance.domain;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Objects;
import java.util.UUID;

/**
 * Immutable breakdown lifecycle. References to machine and employee records
 * are opaque strings until the corresponding master-data contracts are integrated.
 */
public final class MaintenanceBreakdown {
    private final UUID id;
    private final String machineReference;
    private final String problemDescription;
    private final String reportedByReference;
    private final Instant reportedAt;
    private final String technicianReference;
    private final Instant repairStartedAt;
    private final Instant closedAt;
    private final BreakdownStatus status;
    private final List<BreakdownEvent> events;

    private MaintenanceBreakdown(
            UUID id,
            String machineReference,
            String problemDescription,
            String reportedByReference,
            Instant reportedAt,
            String technicianReference,
            Instant repairStartedAt,
            Instant closedAt,
            BreakdownStatus status,
            List<BreakdownEvent> events
    ) {
        this.id = Objects.requireNonNull(id, "id is required");
        this.machineReference = requireText(machineReference, "machineReference");
        this.problemDescription = requireText(problemDescription, "problemDescription");
        this.reportedByReference = requireText(reportedByReference, "reportedByReference");
        this.reportedAt = Objects.requireNonNull(reportedAt, "reportedAt is required");
        this.technicianReference = technicianReference;
        this.repairStartedAt = repairStartedAt;
        this.closedAt = closedAt;
        this.status = Objects.requireNonNull(status, "status is required");
        this.events = List.copyOf(Objects.requireNonNull(events, "events are required"));
    }

    public static MaintenanceBreakdown report(
            String machineReference,
            String problemDescription,
            String reportedByReference,
            Instant reportedAt
    ) {
        Objects.requireNonNull(reportedAt, "reportedAt is required");
        String reporter = requireText(reportedByReference, "reportedByReference");
        BreakdownEvent event = new BreakdownEvent(
                BreakdownEventType.REPORTED, reporter, reportedAt, problemDescription);
        return new MaintenanceBreakdown(
                UUID.randomUUID(), machineReference, problemDescription, reporter, reportedAt,
                null, null, null, BreakdownStatus.REPORTED, List.of(event));
    }

    /**
     * Assignment may be changed while work has not started. Once repair starts,
     * reassignment is intentionally deferred to an approved operational rule.
     */
    public MaintenanceBreakdown assignTechnician(
            String technicianReference,
            String assignedByReference,
            Instant assignedAt
    ) {
        requireStatus(BreakdownStatus.REPORTED, BreakdownStatus.ASSIGNED);
        requireChronological(assignedAt);
        String technician = requireText(technicianReference, "technicianReference");
        BreakdownEvent event = new BreakdownEvent(
                BreakdownEventType.TECHNICIAN_ASSIGNED, assignedByReference, assignedAt, technician);
        return copy(technician, null, null, BreakdownStatus.ASSIGNED, event);
    }

    public MaintenanceBreakdown startRepair(String actingTechnicianReference, Instant startedAt) {
        requireStatus(BreakdownStatus.ASSIGNED);
        requireAssignedTechnician(actingTechnicianReference);
        requireChronological(startedAt);
        BreakdownEvent event = new BreakdownEvent(
                BreakdownEventType.REPAIR_STARTED, actingTechnicianReference, startedAt, "");
        return copy(technicianReference, startedAt, null, BreakdownStatus.IN_PROGRESS, event);
    }

    /**
     * A failed test leaves the breakdown open for further work. Only a passing
     * test by the assigned technician closes the breakdown.
     */
    public MaintenanceBreakdown recordMachineTest(
            String actingTechnicianReference,
            boolean operational,
            String notes,
            Instant testedAt
    ) {
        requireStatus(BreakdownStatus.IN_PROGRESS);
        requireAssignedTechnician(actingTechnicianReference);
        requireChronological(testedAt);
        BreakdownEventType type = operational
                ? BreakdownEventType.MACHINE_TEST_PASSED
                : BreakdownEventType.MACHINE_TEST_FAILED;
        BreakdownEvent event = new BreakdownEvent(type, actingTechnicianReference, testedAt, notes);
        return copy(technicianReference, repairStartedAt,
                operational ? testedAt : null,
                operational ? BreakdownStatus.CLOSED : BreakdownStatus.IN_PROGRESS, event);
    }

    public Duration downtimeAt(Instant observedAt) {
        Objects.requireNonNull(observedAt, "observedAt is required");
        if (observedAt.isBefore(reportedAt)) {
            throw new IllegalArgumentException("observedAt cannot be before reportedAt");
        }
        Instant end = closedAt != null && closedAt.isBefore(observedAt) ? closedAt : observedAt;
        return Duration.between(reportedAt, end);
    }

    private MaintenanceBreakdown copy(
            String newTechnician,
            Instant newRepairStartedAt,
            Instant newClosedAt,
            BreakdownStatus newStatus,
            BreakdownEvent newEvent
    ) {
        var updatedEvents = new java.util.ArrayList<>(events);
        updatedEvents.add(newEvent);
        return new MaintenanceBreakdown(
                id, machineReference, problemDescription, reportedByReference, reportedAt,
                newTechnician, newRepairStartedAt, newClosedAt, newStatus, updatedEvents);
    }

    private void requireStatus(BreakdownStatus... allowed) {
        for (BreakdownStatus candidate : allowed) {
            if (status == candidate) {
                return;
            }
        }
        throw new IllegalStateException("Action is not allowed while breakdown is " + status);
    }

    private void requireAssignedTechnician(String actorReference) {
        String actor = requireText(actorReference, "actingTechnicianReference");
        if (!actor.equals(technicianReference)) {
            throw new IllegalStateException("Only the assigned technician may perform this action");
        }
    }

    private void requireChronological(Instant occurredAt) {
        Objects.requireNonNull(occurredAt, "occurredAt is required");
        Instant previous = events.get(events.size() - 1).occurredAt();
        if (occurredAt.isBefore(previous)) {
            throw new IllegalArgumentException("Event time cannot precede the previous breakdown event");
        }
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }

    public UUID id() { return id; }
    public String machineReference() { return machineReference; }
    public String problemDescription() { return problemDescription; }
    public String reportedByReference() { return reportedByReference; }
    public Instant reportedAt() { return reportedAt; }
    public String technicianReference() { return technicianReference; }
    public Instant repairStartedAt() { return repairStartedAt; }
    public Instant closedAt() { return closedAt; }
    public BreakdownStatus status() { return status; }
    public List<BreakdownEvent> events() { return events; }
}
