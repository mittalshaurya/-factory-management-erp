package com.factoryerp.integration.maintenance;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/** Read-only Maintenance-owned operational summary consumed by the Admin/CEO dashboard. */
public interface MaintenanceOperationsDashboardLookup {
    OperationsSummary summary(LocalDate asOfDate);

    record OperationsSummary(long activeMachines, long activeSchedules, long dueSchedules,
                             long overdueSchedules, long unresolvedFailedInspections,
                             List<Map<String, Object>> inspectionResultsLast30Days) {}
}
