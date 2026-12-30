package com.factoryerp.maintenance.application;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.domain.PreventiveInspectionResult;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRecord;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveInspection;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveInspectionRepository;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveSchedule;
import com.factoryerp.maintenance.persistence.MaintenancePreventiveScheduleRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class MaintenanceMachineRegistryService {
    private final MachineRegistryLookup machines;
    private final MaintenanceBreakdownRepository breakdowns;
    private final MaintenancePreventiveScheduleRepository schedules;
    private final MaintenancePreventiveInspectionRepository inspections;
    private final AuditService audit;
    private final JdbcTemplate jdbc;

    public MaintenanceMachineRegistryService(MachineRegistryLookup machines,
                                             MaintenanceBreakdownRepository breakdowns,
                                             MaintenancePreventiveScheduleRepository schedules,
                                             MaintenancePreventiveInspectionRepository inspections,
                                             AuditService audit, JdbcTemplate jdbc) {
        this.machines = machines;
        this.breakdowns = breakdowns;
        this.schedules = schedules;
        this.inspections = inspections;
        this.audit = audit;
        this.jdbc = jdbc;
    }

    @Transactional(readOnly = true)
    public List<MachineRegistryLookup.MachineSnapshot> listMachines() {
        return machines.listActive();
    }

    @Transactional(readOnly = true)
    public MachineRecordView getMachine(UUID machineId) {
        var machine = machines.findById(machineId)
                .orElseThrow(() -> new NotFoundException("Machine not found."));
        return recordView(machine);
    }

    @Transactional(readOnly = true)
    public MachineRecordView resolveQr(String qrPayload) {
        var machine = machines.findByQrPayload(qrPayload)
                .orElseThrow(() -> new NotFoundException("Machine QR code is invalid."));
        return recordView(machine);
    }

    @Transactional(readOnly = true)
    public List<ScheduleView> listSchedules(UUID machineId) {
        requireMachine(machineId);
        return schedules.findAllByMachineIdOrderByNextDueDateAsc(machineId)
                .stream().map(this::scheduleView).toList();
    }

    @Transactional
    public ScheduleView createSchedule(UUID machineId, ScheduleRequest request, UUID actorId) {
        var machine = requireMachine(machineId);
        if (!machine.active()) {
            throw new ConflictException("A preventive schedule cannot be added to an inactive machine.");
        }
        MaintenancePreventiveSchedule schedule = schedules.saveAndFlush(new MaintenancePreventiveSchedule(
                machineId, requiredText(request.title(), 180, "Schedule title"),
                optionalText(request.instructions(), 20000),
                intervalDays(request.intervalDays()), requiredDate(request.nextDueDate()), actorId));
        audit.record(actorId, "MAINTENANCE_PREVENTIVE_SCHEDULE_CREATED",
                "MAINTENANCE_PREVENTIVE_SCHEDULE", schedule.getId(), "Preventive maintenance schedule created",
                null, scheduleSnapshot(schedule));
        return scheduleView(schedule);
    }

    @Transactional
    public ScheduleView updateSchedule(UUID scheduleId, ScheduleRequest request, UUID actorId) {
        MaintenancePreventiveSchedule schedule = schedules.findByIdForUpdate(scheduleId)
                .orElseThrow(() -> new NotFoundException("Preventive maintenance schedule not found."));
        Map<String, Object> before = scheduleSnapshot(schedule);
        if (Boolean.FALSE.equals(request.active())) {
            var latestInspection = inspections.findTopByScheduleIdOrderByPerformedAtDescIdDesc(scheduleId);
            if (latestInspection.isPresent()
                    && latestInspection.get().getResult() == PreventiveInspectionResult.FAIL) {
                throw new ConflictException("A schedule with an unresolved failed inspection cannot be deactivated. Record a passing inspection first.");
            }
        }
        schedule.update(requiredText(request.title(), 180, "Schedule title"),
                optionalText(request.instructions(), 20000),
                intervalDays(request.intervalDays()), requiredDate(request.nextDueDate()),
                request.active() == null ? schedule.isActive() : request.active(), actorId);
        schedules.saveAndFlush(schedule);
        audit.record(actorId, "MAINTENANCE_PREVENTIVE_SCHEDULE_UPDATED",
                "MAINTENANCE_PREVENTIVE_SCHEDULE", scheduleId, "Preventive maintenance schedule updated",
                before, scheduleSnapshot(schedule));
        return scheduleView(schedule);
    }

    @Transactional
    public InspectionView recordInspection(UUID scheduleId, InspectionRequest request, UUID actorId) {
        MaintenancePreventiveSchedule schedule = schedules.findByIdForUpdate(scheduleId)
                .orElseThrow(() -> new NotFoundException("Preventive maintenance schedule not found."));
        if (!schedule.isActive()) {
            throw new ConflictException("An inspection cannot be recorded against an inactive schedule.");
        }
        var machine = requireMachine(schedule.getMachineId());
        if (!machine.active()) {
            throw new ConflictException("An inspection cannot be recorded against an inactive machine.");
        }
        if (request.result() == null) {
            throw new IllegalArgumentException("Inspection result is required.");
        }
        String notes = optionalText(request.notes(), 4000);

        // Serialize inspection outcomes with Production's stage availability check for this machine.
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(lower(btrim(?)), 0))",
                rs -> { rs.next(); return null; }, machine.machineCode());
        var currentMachine = requireMachine(schedule.getMachineId());
        if (!currentMachine.active()) {
            throw new ConflictException("An inspection cannot be recorded against an inactive machine.");
        }

        Instant performedAt = Instant.now();
        var previousInspection = inspections.findTopByScheduleIdOrderByPerformedAtDescIdDesc(scheduleId);
        if (previousInspection.isPresent() && !performedAt.isAfter(previousInspection.get().getPerformedAt())) {
            performedAt = previousInspection.get().getPerformedAt().plusMillis(1);
        }
        LocalDate dueDateSnapshot = schedule.getNextDueDate();
        MaintenancePreventiveInspection inspection = inspections.saveAndFlush(new MaintenancePreventiveInspection(
                scheduleId, schedule.getMachineId(), dueDateSnapshot, actorId,
                performedAt, request.result(), notes));
        if (request.result() == PreventiveInspectionResult.PASS) {
            schedule.advanceAfterPassingInspection(performedAt.atZone(ZoneId.of("Asia/Kolkata")).toLocalDate(), actorId);
        }
        audit.record(actorId, "MAINTENANCE_PREVENTIVE_INSPECTION_RECORDED",
                "MAINTENANCE_PREVENTIVE_INSPECTION", inspection.getId(),
                notes == null ? "Preventive inspection recorded" : notes,
                null, Map.of("scheduleId", scheduleId.toString(),
                        "machineId", schedule.getMachineId().toString(),
                        "result", request.result().name(),
                        "dueDateSnapshot", dueDateSnapshot.toString(),
                        "nextDueDate", schedule.getNextDueDate().toString()));
        return inspectionView(inspection);
    }

    private MachineRecordView recordView(MachineRegistryLookup.MachineSnapshot machine) {
        Map<UUID, MaintenanceBreakdownRecord> unique = new LinkedHashMap<>();
        breakdowns.findTop100ByMachineIdOrderByReportedAtDesc(machine.id())
                .forEach(record -> unique.put(record.getId(), record));
        breakdowns.findTop100ByMachineReferenceIgnoreCaseOrderByReportedAtDesc(machine.machineCode())
                .forEach(record -> unique.putIfAbsent(record.getId(), record));
        List<BreakdownHistoryView> history = unique.values().stream()
                .sorted((a, b) -> b.getReportedAt().compareTo(a.getReportedAt()))
                .limit(100)
                .map(this::breakdownView).toList();
        List<ScheduleView> scheduleViews = schedules.findAllByMachineIdOrderByNextDueDateAsc(machine.id())
                .stream().map(this::scheduleView).toList();
        List<InspectionView> inspectionViews = inspections
                .findTop100ByMachineIdOrderByPerformedAtDescIdDesc(machine.id())
                .stream().map(this::inspectionView).toList();
        return new MachineRecordView(machine, history, scheduleViews, inspectionViews);
    }

    private MachineRegistryLookup.MachineSnapshot requireMachine(UUID machineId) {
        return machines.findById(machineId)
                .orElseThrow(() -> new NotFoundException("Machine not found."));
    }

    private BreakdownHistoryView breakdownView(MaintenanceBreakdownRecord record) {
        List<BreakdownHistoryEventView> events = record.getEvents().stream()
                .map(event -> new BreakdownHistoryEventView(event.getEventType(),
                        event.getActor().getId(), event.getNote(), event.getOccurredAt())).toList();
        return new BreakdownHistoryView(record.getId(), record.getMachineReference(),
                record.getProblemDescription(), record.getStatus(), record.getReportedAt(),
                record.getRepairStartedAt(), record.getClosedAt(),
                record.getAssignedTechnician() == null ? null : record.getAssignedTechnician().getId(), events);
    }

    private ScheduleView scheduleView(MaintenancePreventiveSchedule schedule) {
        return new ScheduleView(schedule.getId(), schedule.getMachineId(), schedule.getTitle(),
                schedule.getInstructions(), schedule.getIntervalDays(), schedule.getNextDueDate(),
                schedule.isActive(), schedule.getCreatedAt(), schedule.getUpdatedAt());
    }

    private InspectionView inspectionView(MaintenancePreventiveInspection inspection) {
        return new InspectionView(inspection.getId(), inspection.getScheduleId(), inspection.getMachineId(),
                inspection.getDueDateSnapshot(), inspection.getPerformedByAccountId(),
                inspection.getPerformedAt(), inspection.getResult(), inspection.getNotes());
    }

    private Map<String, Object> scheduleSnapshot(MaintenancePreventiveSchedule schedule) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("machineId", schedule.getMachineId().toString());
        value.put("title", schedule.getTitle());
        value.put("instructions", schedule.getInstructions());
        value.put("intervalDays", schedule.getIntervalDays());
        value.put("nextDueDate", schedule.getNextDueDate().toString());
        value.put("active", schedule.isActive());
        return value;
    }

    private int intervalDays(Integer value) {
        if (value == null || value < 1 || value > 3650) {
            throw new IllegalArgumentException("Schedule interval must be between 1 and 3650 days.");
        }
        return value;
    }

    private LocalDate requiredDate(LocalDate value) {
        if (value == null) throw new IllegalArgumentException("Next due date is required.");
        return value;
    }

    private String requiredText(String value, int max, String field) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(field + " is required.");
        String result = value.strip();
        if (result.length() > max) throw new IllegalArgumentException(field + " cannot exceed " + max + " characters.");
        return result;
    }

    private String optionalText(String value, int max) {
        if (value == null || value.isBlank()) return null;
        String result = value.strip();
        if (result.length() > max) throw new IllegalArgumentException("Text cannot exceed " + max + " characters.");
        return result;
    }

    public record ScheduleRequest(String title, String instructions, Integer intervalDays,
                                  LocalDate nextDueDate, Boolean active) {}
    public record InspectionRequest(PreventiveInspectionResult result, String notes) {}
    public record ScheduleView(UUID id, UUID machineId, String title, String instructions,
                               int intervalDays, LocalDate nextDueDate, boolean active,
                               Instant createdAt, Instant updatedAt) {}
    public record InspectionView(UUID id, UUID scheduleId, UUID machineId, LocalDate dueDateSnapshot,
                                 UUID performedByAccountId, Instant performedAt,
                                 PreventiveInspectionResult result, String notes) {}
    public record BreakdownHistoryEventView(String eventType, UUID actorAccountId,
                                             String note, Instant occurredAt) {}
    public record BreakdownHistoryView(UUID id, String machineReference, String problemDescription,
                                       com.factoryerp.maintenance.domain.BreakdownStatus status,
                                       Instant reportedAt, Instant repairStartedAt, Instant closedAt,
                                       UUID assignedTechnicianEmployeeId,
                                       List<BreakdownHistoryEventView> events) {}
    public record MachineRecordView(MachineRegistryLookup.MachineSnapshot machine,
                                    List<BreakdownHistoryView> breakdownHistory,
                                    List<ScheduleView> schedules,
                                    List<InspectionView> inspections) {}
}
