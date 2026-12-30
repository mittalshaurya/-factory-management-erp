package com.factoryerp.maintenance.application;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.warehouse.WarehouseMaintenanceSparePartPort;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.employee.domain.EmploymentStatus;
import com.factoryerp.maintenance.domain.BreakdownEventType;
import com.factoryerp.maintenance.domain.BreakdownStatus;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownEvent;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRecord;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class MaintenanceService {
    private final MaintenanceBreakdownRepository breakdowns;
    private final EmployeeRepository employees;
    private final UserAccountRepository accounts;
    private final AuditService audit;
    private final WarehouseMaintenanceSparePartPort warehouseSpareParts;
    private final JdbcTemplate jdbc;
    private final MachineRegistryLookup machineRegistry;

    public MaintenanceService(MaintenanceBreakdownRepository breakdowns, EmployeeRepository employees,
                              UserAccountRepository accounts, AuditService audit,
                              WarehouseMaintenanceSparePartPort warehouseSpareParts, JdbcTemplate jdbc,
                              MachineRegistryLookup machineRegistry) {
        this.breakdowns = breakdowns;
        this.employees = employees;
        this.accounts = accounts;
        this.audit = audit;
        this.warehouseSpareParts = warehouseSpareParts;
        this.jdbc = jdbc;
        this.machineRegistry = machineRegistry;
    }

    @Transactional
    public BreakdownView report(String machineReference, String description, ErpPrincipal actor) {
        return report(null, machineReference, description, actor);
    }

    @Transactional
    public BreakdownView report(UUID machineId, String machineReference, String description, ErpPrincipal actor) {
        if (machineId != null) {
            var machine = machineRegistry.findById(machineId)
                    .orElseThrow(() -> new NotFoundException("Machine not found."));
            if (!machine.active()) {
                throw new ConflictException("A breakdown cannot be reported against an inactive machine.");
            }
            machineReference = machine.machineCode();
        }
        if (machineReference == null || machineReference.isBlank()) {
            throw new IllegalArgumentException("Select a registered machine or provide a machine reference.");
        }
        String normalizedMachineReference = machineReference.trim();
        if (machineId == null) {
            var registeredByCode = machineRegistry.findByMachineCode(normalizedMachineReference);
            if (registeredByCode.isPresent() && !registeredByCode.get().active()) {
                throw new ConflictException("A breakdown cannot be reported against an inactive registered machine.");
            }
        }
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(lower(btrim(?)), 0))",
                rs -> { rs.next(); return null; }, normalizedMachineReference);
        if (machineId != null) {
            var currentMachine = machineRegistry.findById(machineId)
                    .orElseThrow(() -> new NotFoundException("Machine not found."));
            if (!currentMachine.active()) {
                throw new ConflictException("A breakdown cannot be reported against an inactive machine.");
            }
            normalizedMachineReference = currentMachine.machineCode();
        } else {
            var registeredByCode = machineRegistry.findByMachineCode(normalizedMachineReference);
            if (registeredByCode.isPresent() && !registeredByCode.get().active()) {
                throw new ConflictException("A breakdown cannot be reported against an inactive registered machine.");
            }
        }
        UserAccount account = accounts.getReferenceById(actor.getAccountId());
        Instant now = Instant.now();
        var record = new MaintenanceBreakdownRecord(normalizedMachineReference, machineId, description, account, now);
        record.addEvent(new MaintenanceBreakdownEvent(record, BreakdownEventType.REPORTED.name(),
                account, description, now));
        breakdowns.saveAndFlush(record);
        audit.record(actor.getAccountId(), "MAINTENANCE_BREAKDOWN_REPORTED", "MAINTENANCE_BREAKDOWN",
                record.getId(), null, null, Map.of("machineReference", normalizedMachineReference, "status", "REPORTED"));
        return view(record);
    }

    @Transactional
    public BreakdownView assign(UUID id, UUID technicianId, ErpPrincipal actor) {
        var record = findForUpdate(id);
        Employee technician = employees.findById(technicianId)
                .orElseThrow(() -> new NotFoundException("Technician employee was not found."));
        if (technician.getEmploymentStatus() != EmploymentStatus.ACTIVE) {
            throw new IllegalArgumentException("Only an active employee can be assigned as technician.");
        }
        if (technician.getDepartment() == null || !technician.getDepartment().isActive()
                || !"MAINTENANCE".equals(technician.getDepartment().getCode())) {
            throw new IllegalArgumentException("The assigned technician must belong to the active Maintenance department.");
        }
        record.assign(technician);
        Instant now = Instant.now();
        UserAccount account = accounts.getReferenceById(actor.getAccountId());
        record.addEvent(new MaintenanceBreakdownEvent(record, BreakdownEventType.TECHNICIAN_ASSIGNED.name(),
                account, "Technician employee " + technicianId, now));
        audit.record(actor.getAccountId(), "MAINTENANCE_TECHNICIAN_ASSIGNED", "MAINTENANCE_BREAKDOWN",
                record.getId(), null, Map.of("status", "REPORTED"),
                Map.of("status", "ASSIGNED", "technicianEmployeeId", technicianId.toString()));
        return view(record);
    }

    @Transactional
    public BreakdownView startRepair(UUID id, ErpPrincipal actor) {
        var record = findForUpdate(id);
        Instant now = Instant.now();
        record.startRepair(actor.getEmployeeId(), now);
        UserAccount account = accounts.getReferenceById(actor.getAccountId());
        record.addEvent(new MaintenanceBreakdownEvent(record, BreakdownEventType.REPAIR_STARTED.name(),
                account, null, now));
        audit.record(actor.getAccountId(), "MAINTENANCE_REPAIR_STARTED", "MAINTENANCE_BREAKDOWN",
                record.getId(), null, Map.of("status", "ASSIGNED"), Map.of("status", "IN_PROGRESS"));
        return view(record);
    }

    @Transactional
    public BreakdownView recordMachineTest(UUID id, boolean operational, String note, ErpPrincipal actor) {
        var record = findForUpdate(id);
        Instant now = Instant.now();
        BreakdownStatus before = record.getStatus();
        record.recordMachineTest(actor.getEmployeeId(), operational, now);
        UserAccount account = accounts.getReferenceById(actor.getAccountId());
        String type = operational ? BreakdownEventType.MACHINE_TEST_PASSED.name()
                : BreakdownEventType.MACHINE_TEST_FAILED.name();
        record.addEvent(new MaintenanceBreakdownEvent(record, type, account, note, now));
        String auditNote = note == null ? null : note.substring(0, Math.min(note.length(), 500));
        audit.record(actor.getAccountId(), operational ? "MAINTENANCE_MACHINE_TEST_PASSED"
                        : "MAINTENANCE_MACHINE_TEST_FAILED", "MAINTENANCE_BREAKDOWN",
                record.getId(), auditNote, Map.of("status", before.name()),
                Map.of("status", record.getStatus().name()));
        return view(record);
    }

    @Transactional(readOnly = true)
    public List<WarehouseMaintenanceSparePartPort.ReelAvailability> listAvailableSpareParts() {
        return warehouseSpareParts.listAvailableReels();
    }

    @Transactional(readOnly = true)
    public List<WarehouseMaintenanceSparePartPort.MovementSnapshot> listSparePartUsage(UUID breakdownId) {
        find(breakdownId);
        return warehouseSpareParts.listSparePartMovements(breakdownId);
    }

    @Transactional
    public WarehouseMaintenanceSparePartPort.MovementSnapshot recordSparePartUsage(
            UUID breakdownId, UUID reelId, UUID locationId, java.math.BigDecimal quantity,
            String idempotencyKey, String reason, String fifoOverrideReason, ErpPrincipal actor) {
        var record = findForUpdate(breakdownId);
        UUID employeeId = actor.getEmployeeId();
        if (record.getStatus() != BreakdownStatus.IN_PROGRESS) {
            throw new ConflictException("Spare parts can only be issued while the breakdown repair is in progress.");
        }
        if (employeeId == null || record.getAssignedTechnician() == null
                || !record.getAssignedTechnician().getId().equals(employeeId)) {
            throw new ConflictException("Only the assigned Maintenance technician can record spare-part usage.");
        }
        var movement = warehouseSpareParts.issueSparePart(
                new WarehouseMaintenanceSparePartPort.SparePartIssueCommand(
                        breakdownId, reelId, locationId, quantity, idempotencyKey,
                        reason, fifoOverrideReason, actor.getAccountId()));
        audit.record(actor.getAccountId(), "MAINTENANCE_SPARE_PART_USAGE_RECORDED",
                "MAINTENANCE_BREAKDOWN", breakdownId, reason, null,
                Map.of("warehouseMovementId", movement.movementId().toString(),
                        "itemId", movement.itemId().toString(), "itemCode", movement.itemCode(),
                        "reelId", movement.reelId().toString(), "quantity", movement.quantity().toPlainString(),
                        "movementType", movement.movementType()));
        return movement;
    }

    @Transactional(readOnly = true)
    public BreakdownView get(UUID id) {
        return view(find(id));
    }

    @Transactional(readOnly = true)
    public List<BreakdownView> list(BreakdownStatus status, String machineReference) {
        List<MaintenanceBreakdownRecord> records;
        boolean hasMachine = machineReference != null && !machineReference.isBlank();
        if (status != null && hasMachine)
            records = breakdowns.findTop200ByStatusAndMachineReferenceOrderByReportedAtDesc(status, machineReference.strip());
        else if (status != null) records = breakdowns.findTop200ByStatusOrderByReportedAtDesc(status);
        else if (hasMachine)
            records = breakdowns.findTop200ByMachineReferenceOrderByReportedAtDesc(machineReference.strip());
        else records = breakdowns.findTop200ByOrderByReportedAtDesc();
        return records.stream().map(this::view).toList();
    }

    private MaintenanceBreakdownRecord find(UUID id) {
        return breakdowns.findById(id)
                .orElseThrow(() -> new NotFoundException("Maintenance breakdown was not found."));
    }

    private MaintenanceBreakdownRecord findForUpdate(UUID id) {
        return breakdowns.findByIdForUpdate(id)
                .orElseThrow(() -> new NotFoundException("Maintenance breakdown was not found."));
    }

    private BreakdownView view(MaintenanceBreakdownRecord record) {
        var events = record.getEvents().stream().map(event -> new BreakdownEventView(
                event.getEventType(), event.getActor().getId(), event.getNote(), event.getOccurredAt())).toList();
        return new BreakdownView(record.getId(), record.getMachineReference(), record.getMachineId(), record.getProblemDescription(),
                record.getReportedBy().getId(),
                record.getAssignedTechnician() == null ? null : record.getAssignedTechnician().getId(),
                record.getStatus(), record.getReportedAt(), record.getRepairStartedAt(),
                record.getClosedAt(), events);
    }

    public record BreakdownView(UUID id, String machineReference, UUID machineId, String problemDescription,
                                UUID reportedByAccountId, UUID assignedTechnicianEmployeeId,
                                BreakdownStatus status, Instant reportedAt, Instant repairStartedAt,
                                Instant closedAt, List<BreakdownEventView> events) {}
    public record BreakdownEventView(String eventType, UUID actorAccountId, String note, Instant occurredAt) {}
}
