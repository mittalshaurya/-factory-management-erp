package com.factoryerp.admin;

import com.factoryerp.employee.repository.AttendanceRecordRepository;
import com.factoryerp.integration.maintenance.MaintenanceOperationsDashboardLookup;
import com.factoryerp.common.FactoryBusinessDate;
import com.factoryerp.employee.domain.AttendanceStatus;
import com.factoryerp.employee.domain.EmploymentStatus;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import java.util.List;
import java.util.LinkedHashMap;
import java.util.ArrayList;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.EnumMap;
import java.util.Map;

@RestController
@RequestMapping("/api/admin/dashboard")
public class AdminDashboardController {
    private final EmployeeRepository employees;
    private final UserAccountRepository accounts;
    private final AttendanceRecordRepository attendance;
    private final JdbcTemplate jdbc;
    private final MaintenanceOperationsDashboardLookup maintenanceDashboard;

    public AdminDashboardController(EmployeeRepository employees, UserAccountRepository accounts,
                                    AttendanceRecordRepository attendance, JdbcTemplate jdbc,
                                    MaintenanceOperationsDashboardLookup maintenanceDashboard) {
        this.employees = employees;
        this.accounts = accounts;
        this.attendance = attendance;
        this.jdbc = jdbc;
        this.maintenanceDashboard = maintenanceDashboard;
    }

    @GetMapping("/summary")
    @PreAuthorize("hasAuthority('admin:dashboard:summary:read')")
    public DashboardSummary summary() {
        LocalDate today = FactoryBusinessDate.today();
        Map<AttendanceStatus, Long> todayAttendance = new EnumMap<>(AttendanceStatus.class);
        for (AttendanceStatus status : AttendanceStatus.values()) {
            todayAttendance.put(status, attendance.countByAttendanceDateAndStatus(today, status));
        }
        return new DashboardSummary(today, YearMonth.from(today),
                employees.countByEmploymentStatus(EmploymentStatus.ACTIVE),
                employees.countByEmploymentStatus(EmploymentStatus.ARCHIVED),
                accounts.countByEnabledTrue(), Map.copyOf(todayAttendance));
    }


    /**
     * Consolidated read-only factory operations view. Values are aggregates from
     * each owning module; this endpoint does not mutate module-owned records.
     */
    @GetMapping("/operations")
    @PreAuthorize("hasAuthority('admin:dashboard:operations:read')")
    public Map<String, Object> operations() {
        LocalDate today = FactoryBusinessDate.today();
        Map<String, Object> result = new LinkedHashMap<>();

        result.put("asOfDate", today.toString());
        result.put("salesOrderStatuses", counts("""
                SELECT status AS label, COUNT(*) AS value
                FROM sales_orders GROUP BY status ORDER BY status
                """));
        result.put("salesDeliveryOutcomes", counts("""
                SELECT outcome AS label, COUNT(*) AS value
                FROM sales_dispatch_delivery_confirmations
                WHERE confirmed_at >= CURRENT_DATE - INTERVAL '30 days'
                GROUP BY outcome ORDER BY outcome
                """));
        result.put("salesDispatchRequestStatuses", counts("""
                SELECT status AS label, COUNT(*) AS value
                FROM sales_dispatch_requests GROUP BY status ORDER BY status
                """));
        result.put("purchaseSummary", Map.of(
                "purchaseOrders", scalar("SELECT COUNT(*) FROM purchase_orders"),
                "goodsReceiptsLast30Days", scalar("SELECT COUNT(*) FROM goods_receipts WHERE receipt_date >= CURRENT_DATE - INTERVAL '30 days'"),
                "overduePurchaseOrdersWithOutstandingLines", scalar("""
                        SELECT COUNT(DISTINCT po.id)
                        FROM purchase_orders po
                        JOIN purchase_order_lines pol ON pol.purchase_order_id = po.id
                        LEFT JOIN (
                            SELECT grl.purchase_order_line_id, SUM(grl.received_quantity) AS received_quantity
                            FROM goods_receipt_lines grl
                            JOIN goods_receipts gr ON gr.id = grl.goods_receipt_id
                            GROUP BY grl.purchase_order_line_id
                        ) received ON received.purchase_order_line_id = pol.id
                        WHERE po.expected_delivery_date < CURRENT_DATE
                          AND pol.ordered_quantity > COALESCE(received.received_quantity, 0)
                        """)));

        result.put("overdueOpenSalesOrders", scalar("""
                SELECT COUNT(*) FROM sales_orders
                WHERE status NOT IN ('CANCELLED','CLOSED')
                  AND due_date < CURRENT_DATE
                """));

        result.put("productionJobCardStatuses", counts("""
                SELECT status AS label, COUNT(*) AS value
                FROM production_job_cards GROUP BY status ORDER BY status
                """));
        result.put("productionBufferJobCards", scalar("""
                SELECT COUNT(*) FROM production_job_cards WHERE buffer_stock = TRUE
                """));
        result.put("productionWipByUnit", jdbc.queryForList("""
                SELECT quantity_unit AS unit_code,
                       COUNT(*) AS job_cards_with_wip,
                       COALESCE(SUM(available_quantity), 0) AS available_quantity
                FROM production_corrugated_wip
                WHERE available_quantity > 0
                GROUP BY quantity_unit ORDER BY quantity_unit
                """));

        result.put("productionStageLast30Days", jdbc.queryForList("""
                SELECT stage AS label,
                       COUNT(*) AS records,
                       COALESCE(SUM(output_quantity), 0) AS output,
                       COALESCE(SUM(wastage_quantity), 0) AS wastage,
                       unit
                FROM production_stage_records
                WHERE operation_date >= CURRENT_DATE - INTERVAL '30 days'
                GROUP BY stage, unit ORDER BY stage, unit
                """));

        result.put("dispatchShipmentStatuses", counts("""
                SELECT status AS label, COUNT(*) AS value
                FROM dispatch_shipments GROUP BY status ORDER BY status
                """));
        result.put("dispatchDeliveryStatuses", counts("""
                SELECT transporter_delivery_status AS label, COUNT(*) AS value
                FROM dispatch_shipments GROUP BY transporter_delivery_status
                ORDER BY transporter_delivery_status
                """));
        result.put("recentTransportAssignments", jdbc.queryForList("""
                SELECT 'TRANSPORTER' AS record_type, transporter_reference AS reference,
                       COALESCE(transporter_snapshot ->> 'name', transporter_reference) AS display_name,
                       MAX(updated_at) AS last_used_at
                FROM dispatch_shipments
                WHERE transporter_reference IS NOT NULL AND btrim(transporter_reference) <> ''
                GROUP BY transporter_reference, transporter_snapshot ->> 'name'
                UNION ALL
                SELECT 'VEHICLE', vehicle_reference,
                       COALESCE(vehicle_snapshot ->> 'registrationNumber', vehicle_reference),
                       MAX(updated_at)
                FROM dispatch_shipments
                WHERE vehicle_reference IS NOT NULL AND btrim(vehicle_reference) <> ''
                GROUP BY vehicle_reference, vehicle_snapshot ->> 'registrationNumber'
                UNION ALL
                SELECT 'DRIVER', driver_reference,
                       COALESCE(driver_snapshot ->> 'name', driver_reference),
                       MAX(updated_at)
                FROM dispatch_shipments
                WHERE driver_reference IS NOT NULL AND btrim(driver_reference) <> ''
                GROUP BY driver_reference, driver_snapshot ->> 'name'
                ORDER BY last_used_at DESC
                LIMIT 30
                """));

        result.put("warehouseOnHandByItemType", jdbc.queryForList("""
                SELECT COALESCE(i.item_type, 'UNCLASSIFIED') AS label,
                       u.code AS unit_code,
                       COALESCE(SUM(
                           CASE WHEN m.destination_location_id IS NOT NULL THEN m.quantity ELSE 0 END
                         - CASE WHEN m.source_location_id IS NOT NULL THEN m.quantity ELSE 0 END
                       ), 0) AS value
                FROM items i
                JOIN units_of_measure u ON u.id = i.base_unit_id
                LEFT JOIN warehouse_stock_movements m ON m.item_id = i.id
                WHERE i.active = TRUE
                GROUP BY COALESCE(i.item_type, 'UNCLASSIFIED'), u.code
                ORDER BY label, unit_code
                """));
        result.put("warehouseActiveReservationsByItemType", jdbc.queryForList("""
                SELECT COALESCE(i.item_type, 'UNCLASSIFIED') AS label,
                       u.code AS unit_code,
                       COALESCE(SUM(r.quantity), 0) AS value
                FROM items i
                JOIN units_of_measure u ON u.id = i.base_unit_id
                LEFT JOIN warehouse_stock_reservations r
                  ON r.item_id = i.id AND r.status = 'ACTIVE'
                WHERE i.active = TRUE
                GROUP BY COALESCE(i.item_type, 'UNCLASSIFIED'), u.code
                ORDER BY label, unit_code
                """));

        result.put("qualityLatestFinishedBoxDispositions", jdbc.queryForList("""
                SELECT disposition AS label, COUNT(*) AS value
                FROM (
                    SELECT DISTINCT ON (warehouse_finished_box_id)
                           warehouse_finished_box_id, disposition
                    FROM quality_finished_box_inspections
                    ORDER BY warehouse_finished_box_id, inspected_at DESC, id DESC
                ) latest
                GROUP BY disposition ORDER BY disposition
                """));
        result.put("maintenanceBreakdownStatuses", counts("""
                SELECT status AS label, COUNT(*) AS value
                FROM maintenance_breakdowns GROUP BY status ORDER BY status
                """));
        result.put("maintenancePreventiveMaintenance", maintenanceDashboard.summary(today));
        result.put("recentAuditEvents24h", scalar("""
                SELECT COUNT(*) FROM audit_events
                WHERE occurred_at >= CURRENT_TIMESTAMP - INTERVAL '24 hours'
                """));
        result.put("financialSummary", Map.of(
                "status", "PARTIAL_MANAGEMENT_ESTIMATE",
                "salesOrderValueByCurrency", jdbc.queryForList("""
                        WITH latest_terms AS (
                            SELECT DISTINCT ON (sales_order_id) sales_order_id, sales_order_revision,
                                   currency_code, order_value
                            FROM sales_order_commercial_terms
                            ORDER BY sales_order_id, terms_revision DESC
                        )
                        SELECT latest_terms.currency_code, SUM(latest_terms.order_value) AS value
                        FROM latest_terms
                        JOIN sales_orders so ON so.id = latest_terms.sales_order_id
                        WHERE so.status <> 'CANCELLED'
                          AND latest_terms.sales_order_revision = so.revision_number
                        GROUP BY latest_terms.currency_code ORDER BY latest_terms.currency_code
                        """),
                "unpricedOpenSalesOrders", scalar("""
                        SELECT COUNT(*) FROM sales_orders so
                        WHERE so.status NOT IN ('CANCELLED','CLOSED')
                          AND NOT EXISTS (
                              SELECT 1 FROM sales_order_commercial_terms t
                              WHERE t.sales_order_id = so.id
                                AND t.sales_order_revision = so.revision_number
                          )
                        """),
                "productionMaterialCostByCurrency", jdbc.queryForList("""
                        SELECT currency_code, SUM(material_cost) AS value
                        FROM production_material_consumptions
                        WHERE material_cost IS NOT NULL
                        GROUP BY currency_code ORDER BY currency_code
                        """),
                "unpricedProductionMaterialConsumptions", scalar("""
                        SELECT COUNT(*) FROM production_material_consumptions
                        WHERE material_cost IS NULL
                        """),
                "profitabilityStatus", "NOT_AVAILABLE",
                "profitabilityReason", "Material estimate excludes taxes, freight, labour, overhead, returns after consumption and other operating costs. Order value and material cost are not a complete margin or accounting result; currencies are kept separate."));
        return Map.copyOf(result);
    }

    private List<Map<String, Object>> counts(String sql) {
        return jdbc.queryForList(sql);
    }

    private long scalar(String sql) {
        Long value = jdbc.queryForObject(sql, Long.class);
        return value == null ? 0L : value;
    }

    public record DashboardSummary(LocalDate asOfDate, YearMonth currentMonth,
                                   long activeEmployees, long archivedEmployees,
                                   long enabledAccounts, Map<AttendanceStatus, Long> attendanceToday) {}
}
