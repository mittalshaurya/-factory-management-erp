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
    public Optional<BlockingBreakdownSnapshot> findBlockingBreakdown(String machineReference) {
        if (machineReference == null || machineReference.isBlank()) return Optional.empty();
        String normalized = machineReference.trim();

        // Serialize this lookup with Maintenance breakdown reporting for the same
        // normalized machine key. The caller's transaction retains the lock through
        // the Production stage insert.
        jdbc.query("SELECT pg_advisory_xact_lock(hashtextextended(lower(btrim(?)), 0))",
                rs -> { rs.next(); return null; }, normalized);

        return jdbc.query("""
                SELECT id, machine_reference, status, reported_at
                FROM maintenance_breakdowns
                WHERE lower(btrim(machine_reference)) = lower(btrim(?))
                  AND status <> 'CLOSED'
                ORDER BY reported_at, id
                LIMIT 1
                """, (rs, row) -> new BlockingBreakdownSnapshot(
                rs.getObject("id", UUID.class),
                rs.getString("machine_reference"),
                rs.getString("status"),
                rs.getTimestamp("reported_at").toInstant()), normalized)
                .stream().findFirst();
    }
}
