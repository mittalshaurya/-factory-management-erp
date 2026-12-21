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
            assertEquals(3, scalarInt(connection, "SELECT COUNT(*) FROM roles"));
            assertEquals(12, scalarInt(connection, "SELECT COUNT(*) FROM permissions"));
            assertEquals(12, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'ADMIN'"));
            assertTrue(scalarBoolean(connection,
                    "SELECT to_regclass('public.employee_code_seq') IS NOT NULL"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'public' "
                            + "AND indexname = 'uq_employee_active_qr')"));
            assertEquals(9, scalarInt(connection,
                    "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' "
                            + "AND table_name IN ('quality_reports', 'quality_observations', "
                            + "'glue_inspection_reports', 'glue_inspection_entries', "
                            + "'quality_instruments', 'instrument_calibrations', "
                            + "'quality_special_attention_cases', 'quality_secondary_inspections', "
                            + "'quality_admin_reviews')"));
            assertEquals(0, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' AND permission_code LIKE 'quality:%'"));
            assertEquals(2, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR'"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR' AND permission_code = 'quality:read')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR' AND permission_code = 'quality:report')"));
            assertEquals(0, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'QUALITY_INSPECTOR' AND permission_code IN ('quality:special-attention:review', 'quality:instruments:manage')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'quality:report')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'quality:special-attention:review')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_quality_observation_slot')"));
        }

        // A second run against the same disposable database must not duplicate
        // seed data or reapply the versioned migration.
        flyway.migrate();
        assertEquals(2, flyway.info().applied().length);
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
