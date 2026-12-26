package com.factoryerp.maintenance.integration;

import com.factoryerp.integration.maintenance.MaintenanceMachineAvailabilityLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Maintenance-owned read adapter; Production never reads Maintenance persistence directly. */
@Service
public class MaintenanceMachineAvailabilityAdapter implements MaintenanceMachineAvailabilityLookup {
    private final JdbcTemplate jdbc;

    public MaintenanceMachineAvailabilityAdapter(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public Optional<BlockingMachineConditionSnapshot> findBlockingCondition(String machineReference) {
        if (machineReference == null || machineReference.isBlank()) return Optional.empty();
        String normalized = machineReference.trim();

        // Serialize availability checks with breakdown reports and preventive inspections for this machine.
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(lower(btrim(?)), 0))",
                rs -> { rs.next(); return null; }, normalized);

        record MachineState(UUID id, String machineCode, boolean active, java.time.Instant updatedAt) {}
        MachineState machine = jdbc.query("""
                SELECT id, machine_code, active, updated_at
                FROM master_machines
                WHERE lower(btrim(machine_code)) = lower(btrim(?))
                LIMIT 1
                """, (rs, row) -> new MachineState(rs.getObject("id", UUID.class),
                rs.getString("machine_code"), rs.getBoolean("active"), rs.getTimestamp("updated_at").toInstant()), normalized)
                .stream().findFirst().orElse(null);

        if (machine != null && !machine.active()) {
            return Optional.of(new BlockingMachineConditionSnapshot(machine.id(), machine.machineCode(),
                    "MACHINE_INACTIVE", "INACTIVE", "Machine is administratively inactive.",
                    machine.updatedAt()));
        }

        if (machine != null) {
            var failedInspection = jdbc.query("""
                    SELECT i.id, s.title, i.performed_at
                    FROM maintenance_preventive_inspections i
                    JOIN maintenance_preventive_schedules s ON s.id = i.schedule_id
                    WHERE i.machine_id = ?
                      AND i.result = 'FAIL'
                      AND NOT EXISTS (
                          SELECT 1
                          FROM maintenance_preventive_inspections later
                          WHERE later.schedule_id = i.schedule_id
                            AND (later.performed_at > i.performed_at
                              OR (later.performed_at = i.performed_at AND later.id > i.id))
                      )
                    ORDER BY i.performed_at, i.id
                    LIMIT 1
                    """, (rs, row) -> new BlockingMachineConditionSnapshot(
                    rs.getObject("id", UUID.class), machine.machineCode(),
                    "PREVENTIVE_INSPECTION_FAILED", "FAIL",
                    "Preventive inspection failed: " + rs.getString("title"),
                    rs.getTimestamp("performed_at").toInstant()), machine.id())
                    .stream().findFirst();
            if (failedInspection.isPresent()) return failedInspection;
        }

        return jdbc.query("""
                SELECT id, machine_reference, status, reported_at
                FROM maintenance_breakdowns
                WHERE lower(btrim(machine_reference)) = lower(btrim(?))
                  AND status <> 'CLOSED'
                ORDER BY reported_at, id
                LIMIT 1
                """, (rs, row) -> new BlockingMachineConditionSnapshot(
                rs.getObject("id", UUID.class),
                rs.getString("machine_reference"),
                "OPEN_BREAKDOWN",
                rs.getString("status"),
                "Open Maintenance breakdown: " + rs.getString("status"),
                rs.getTimestamp("reported_at").toInstant()), normalized)
                .stream().findFirst();
    }
}
