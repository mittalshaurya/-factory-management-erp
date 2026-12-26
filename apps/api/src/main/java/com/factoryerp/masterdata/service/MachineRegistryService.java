package com.factoryerp.masterdata.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.masterdata.domain.Machine;
import com.factoryerp.masterdata.repository.MachineRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class MachineRegistryService {
    private final MachineRepository machines;
    private final AuditService audit;
    private final JdbcTemplate jdbc;

    public MachineRegistryService(MachineRepository machines, AuditService audit, JdbcTemplate jdbc) {
        this.machines = machines;
        this.audit = audit;
        this.jdbc = jdbc;
    }

    @Transactional(readOnly = true)
    public List<MachineView> listMachines() {
        return machines.findAllByOrderByMachineCodeAsc().stream().map(this::view).toList();
    }

    @Transactional
    public MachineView createMachine(MachineRequest input, UUID actorId) {
        String code = normalizeCode(input.machineCode());
        lockMachineReference(code);
        if (machines.findByMachineCodeIgnoreCase(code).isPresent()) {
            throw new ConflictException("A machine with this code already exists.");
        }
        Machine machine = machines.saveAndFlush(new Machine(code,
                requiredText(input.name(), 180, "Machine name"),
                requiredText(input.machineType(), 60, "Machine type"),
                optionalText(input.manufacturer(), 120),
                optionalText(input.modelNumber(), 120),
                optionalText(input.serialNumber(), 120),
                optionalText(input.specificationNotes(), 20000),
                input.installationDate(),
                optionalText(input.locationDescription(), 200),
                actorId));
        audit.record(actorId, "MASTER_MACHINE_CREATED", "MASTER_MACHINE", machine.getId(),
                "Machine master created", null, snapshot(machine));
        return view(machine);
    }

    @Transactional
    public MachineView updateMachine(UUID id, MachineUpdateRequest input, UUID actorId) {
        Machine machine = machines.findByIdForUpdate(id)
                .orElseThrow(() -> new NotFoundException("Machine not found."));
        lockMachineReference(machine.getMachineCode());
        Map<String, Object> before = snapshot(machine);
        machine.update(requiredText(input.name(), 180, "Machine name"),
                requiredText(input.machineType(), 60, "Machine type"),
                optionalText(input.manufacturer(), 120),
                optionalText(input.modelNumber(), 120),
                optionalText(input.serialNumber(), 120),
                optionalText(input.specificationNotes(), 20000),
                input.installationDate(),
                optionalText(input.locationDescription(), 200),
                input.active() == null ? machine.isActive() : input.active(), actorId);
        machines.saveAndFlush(machine);
        audit.record(actorId, "MASTER_MACHINE_UPDATED", "MASTER_MACHINE", id,
                machine.isActive() ? "Machine master updated" : "Machine master deactivated",
                before, snapshot(machine));
        return view(machine);
    }

    private void lockMachineReference(String machineCode) {
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(lower(btrim(?)), 0))",
                rs -> { rs.next(); return null; }, machineCode);
    }

    private String normalizeCode(String value) {
        String code = requiredText(value, 64, "Machine code").toUpperCase(java.util.Locale.ROOT);
        if (!code.matches("[A-Z0-9][A-Z0-9._/-]*")) {
            throw new IllegalArgumentException("Machine code may contain only letters, numbers, dot, underscore, slash and hyphen.");
        }
        return code;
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

    private MachineView view(Machine machine) {
        return new MachineView(machine.getId(), machine.getMachineCode(), machine.getName(),
                machine.getMachineType(), machine.getManufacturer(), machine.getModelNumber(),
                machine.getSerialNumber(), machine.getSpecificationNotes(), machine.getInstallationDate(),
                machine.getLocationDescription(), machine.isActive(), machine.getQrPayload(),
                machine.getCreatedAt(), machine.getUpdatedAt());
    }

    private Map<String, Object> snapshot(Machine machine) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("machineCode", machine.getMachineCode());
        value.put("name", machine.getName());
        value.put("machineType", machine.getMachineType());
        value.put("manufacturer", machine.getManufacturer());
        value.put("modelNumber", machine.getModelNumber());
        value.put("serialNumber", machine.getSerialNumber());
        value.put("specificationNotes", machine.getSpecificationNotes());
        value.put("installationDate", machine.getInstallationDate() == null ? null : machine.getInstallationDate().toString());
        value.put("locationDescription", machine.getLocationDescription());
        value.put("active", machine.isActive());
        return value;
    }

    public record MachineRequest(String machineCode, String name, String machineType,
                                 String manufacturer, String modelNumber, String serialNumber,
                                 String specificationNotes, LocalDate installationDate,
                                 String locationDescription) {}
    public record MachineUpdateRequest(String name, String machineType, String manufacturer,
                                       String modelNumber, String serialNumber, String specificationNotes,
                                       LocalDate installationDate, String locationDescription, Boolean active) {}
    public record MachineView(UUID id, String machineCode, String name, String machineType,
                              String manufacturer, String modelNumber, String serialNumber,
                              String specificationNotes, LocalDate installationDate,
                              String locationDescription, boolean active, String qrPayload,
                              Instant createdAt, Instant updatedAt) {}
}
