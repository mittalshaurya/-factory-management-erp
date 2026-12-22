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

/**
 * Runs only when a disposable migration-test database is supplied through
 * environment variables. CI provides PostgreSQL 19; ordinary unit-test runs
 * without that service skip this integration test.
 */
class PostgreSql19FlywayMigrationTest {

    @Test
    void appliesTheFreshSchemaAndIsIdempotentOnPostgreSql19() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");

        assumeTrue(url != null && !url.isBlank(),
                "Set ERP_MIGRATION_TEST_DB_URL to run the disposable PostgreSQL migration test.");
        assumeTrue(username != null && !username.isBlank(),
                "Set ERP_MIGRATION_TEST_DB_USERNAME to run the disposable PostgreSQL migration test.");
        assumeTrue(password != null,
                "Set ERP_MIGRATION_TEST_DB_PASSWORD to run the disposable PostgreSQL migration test.");

        Flyway flyway = Flyway.configure()
                .dataSource(url, username, password)
                .locations("classpath:db/migration")
                .cleanDisabled(true)
                .load();

        flyway.migrate();

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection,
                    "SELECT current_setting('server_version_num')::integer / 10000"),
                    "The disposable CI database must be PostgreSQL 19.");
            assertEquals(7, scalarInt(connection, "SELECT COUNT(*) FROM departments"));
            assertEquals(2, scalarInt(connection, "SELECT COUNT(*) FROM roles"));
            assertEquals(12, scalarInt(connection, "SELECT COUNT(*) FROM permissions"));
            assertEquals(12, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'ADMIN'"));
            assertEquals(0, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE'"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.employee_code_seq') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'public' "
                            + "AND indexname = 'uq_employee_active_qr')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.units_of_measure') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.items') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.item_unit_conversions') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.storage_locations') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'public' "
                            + "AND indexname = 'uq_item_single_base_conversion')"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.warehouse_inwards') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.stock_reels') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.stock_movements') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.stock_reservations') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.stocktakes') IS NOT NULL"));
            assertTrue(scalarBoolean(connection, "SELECT to_regclass('public.stocktake_lines') IS NOT NULL"));
        }

        // A second run against the same disposable database must not duplicate
        // seed data or reapply either versioned migration.
        flyway.migrate();
        assertEquals(3, flyway.info().applied().length);
        assertEquals(0, flyway.info().pending().length);
    }

    private static int scalarInt(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            assertTrue(result.next(), "Expected a row for query: " + sql);
            return result.getInt(1);
        }
    }

    private static boolean scalarBoolean(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            assertTrue(result.next(), "Expected a row for query: " + sql);
            return result.getBoolean(1);
        }
    }
}
