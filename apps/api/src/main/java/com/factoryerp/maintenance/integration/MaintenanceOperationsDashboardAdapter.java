package com.factoryerp.maintenance.integration;

import com.factoryerp.integration.maintenance.MaintenanceOperationsDashboardLookup;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/** Maintenance-owned read adapter; the dashboard receives aggregates, not Maintenance records. */
@Service
public class MaintenanceOperationsDashboardAdapter implements MaintenanceOperationsDashboardLookup {
    private final JdbcTemplate jdbc;
    private final MachineRegistryLookup machines;

    public MaintenanceOperationsDashboardAdapter(JdbcTemplate jdbc, MachineRegistryLookup machines) {
        this.jdbc = jdbc;
        this.machines = machines;
    }

    @Override
    @Transactional(readOnly = true)
    public OperationsSummary summary(LocalDate asOfDate) {
        if (asOfDate == null) throw new IllegalArgumentException("Dashboard business date is required.");
        long activeSchedules = scalar("SELECT COUNT(*) FROM maintenance_preventive_schedules WHERE active = TRUE");
        long dueSchedules = scalar("""
                SELECT COUNT(*) FROM maintenance_preventive_schedules
                WHERE active = TRUE AND next_due_date <= ?
                """, asOfDate);
        long overdueSchedules = scalar("""
                SELECT COUNT(*) FROM maintenance_preventive_schedules
                WHERE active = TRUE AND next_due_date < ?
                """, asOfDate);
        long unresolvedFailedInspections = scalar("""
                SELECT COUNT(*)
                FROM (
                    SELECT DISTINCT ON (schedule_id) schedule_id, result
                    FROM maintenance_preventive_inspections
                    ORDER BY schedule_id, performed_at DESC, id DESC
                ) latest
                WHERE result = 'FAIL'
                """);
        List<Map<String, Object>> outcomes = jdbc.queryForList("""
                SELECT result AS label, COUNT(*) AS value
                FROM maintenance_preventive_inspections
                WHERE performed_at >= CURRENT_TIMESTAMP - INTERVAL '30 days'
                GROUP BY result ORDER BY result
                """);
        return new OperationsSummary(machines.listActive().size(), activeSchedules, dueSchedules,
                overdueSchedules, unresolvedFailedInspections, outcomes);
    }

    private long scalar(String sql, Object... arguments) {
        Long value = jdbc.queryForObject(sql, Long.class, arguments);
        return value == null ? 0L : value;
    }
}
