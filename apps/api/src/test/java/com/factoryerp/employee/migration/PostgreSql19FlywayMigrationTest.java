package com.factoryerp.employee.migration;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

/** Runs only against the disposable PostgreSQL database supplied by CI. */
class PostgreSql19FlywayMigrationTest {
    @Test
    void appliesTheFreshSchemaAndIsIdempotentOnPostgreSql19() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        assumeTrue(url != null && !url.isBlank(), "Disposable PostgreSQL migration DB is required.");
        assumeTrue(username != null && !username.isBlank(), "Disposable PostgreSQL username is required.");
        assumeTrue(password != null, "Disposable PostgreSQL password is required.");

        Flyway flyway = Flyway.configure().dataSource(url, username, password)
                .locations("classpath:db/migration").cleanDisabled(true).load();
        flyway.migrate();

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection, "SELECT current_setting('server_version_num')::integer / 10000"));
            assertEquals(7, scalarInt(connection, "SELECT COUNT(*) FROM departments"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM roles WHERE code = 'ADMIN')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM roles WHERE code = 'PURCHASE_MANAGER')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM roles WHERE code = 'WAREHOUSE_MANAGER')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM roles WHERE code = 'QUALITY_MANAGER')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'dispatch:transport:manage')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'quality:finished-box:inspect')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'QUALITY_MANAGER' AND permission_code = 'quality:finished-box:inspect')"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.employee_code_seq') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.production_job_cards') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.production_corrugated_wip') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.units_of_measure') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.items') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.item_unit_conversions') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.storage_locations') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_inwards') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_stock_reels') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_stock_movements') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_stock_reservations') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_stocktakes') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_stocktake_lines') IS NOT NULL"));
            assertEquals(11, scalarInt(connection, "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_name IN ('quality_reports', 'quality_observations', 'glue_inspection_reports', 'glue_inspection_entries', 'quality_instruments', 'instrument_calibrations', 'quality_special_attention_cases', 'quality_secondary_inspections', 'quality_admin_reviews', 'quality_pdi_reports', 'incoming_kraft_paper_reports')"));
            assertEquals(2, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR'"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR' AND permission_code = 'quality:read')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR' AND permission_code = 'quality:report')"));
            assertEquals(0, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' AND permission_code LIKE 'quality:%'"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.maintenance_breakdowns') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.maintenance_breakdown_events') IS NOT NULL"));
            assertEquals(2, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'MAINTENANCE_TECHNICIAN'"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'MAINTENANCE_TECHNICIAN' AND permission_code = 'maintenance:read')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'MAINTENANCE_TECHNICIAN' AND permission_code = 'maintenance:work')"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.suppliers') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.purchase_orders') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.purchase_order_lines') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.goods_receipts') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.goods_receipt_lines') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.sales_customers') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.dispatch_shipments') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.dispatch_transporter_updates') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.dispatch_loading_events') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'ADMIN' AND permission_code = 'dispatch:transport:manage')"));
            assertEquals(0, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' AND permission_code LIKE 'dispatch:%'"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'sales:read')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'sales:write')"));
            assertEquals(2, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'ADMIN' AND permission_code LIKE 'sales:%'"));
            assertEquals(0, scalarInt(connection, "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' AND permission_code LIKE 'sales:%'"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'purchases:read')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'purchases:write')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'quality:special-attention:review')"));
            assertTrue(scalarBoolean(connection, "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'quality:instruments:manage')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public' AND indexname='uq_employee_active_qr')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public' AND indexname='uq_production_wip_single_reversal')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='ck_production_wip_reversal_link')"));
        }

        int appliedMigrationCount = flyway.info().applied().length;
        assertTrue(appliedMigrationCount > 29,
                "The consolidated schema must include migrations added after the original 29-migration baseline.");

        flyway.migrate();
        assertEquals(appliedMigrationCount, flyway.info().applied().length,
                "A second migrate call must not apply any additional migration.");
        assertEquals(0, flyway.info().pending().length);
    }

    private static int scalarInt(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql); ResultSet result = statement.executeQuery()) {
            assertTrue(result.next(), "Expected a row for query: " + sql);
            return result.getInt(1);
        }
    }
    private static boolean scalarBoolean(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql); ResultSet result = statement.executeQuery()) {
            assertTrue(result.next(), "Expected a row for query: " + sql);
            return result.getBoolean(1);
        }
    }
}
