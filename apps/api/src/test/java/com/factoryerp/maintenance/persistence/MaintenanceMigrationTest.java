package com.factoryerp.maintenance.persistence;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

class MaintenanceMigrationTest {

    @Test
    void verifiesMaintenanceSchemaAndTechnicianRoleOnDisposablePostgres() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");

        assumeTrue(url != null && !url.isBlank(), "Disposable migration-test database is not configured.");
        assumeTrue(username != null && !username.isBlank(), "Migration-test username is not configured.");
        assumeTrue(password != null, "Migration-test password is not configured.");

        Flyway flyway = Flyway.configure()
                .dataSource(url, username, password)
                .locations("classpath:db/migration")
                .cleanDisabled(true)
                .load();

        // Another migration test may already have applied the shared disposable database migrations.
        flyway.migrate();
        int appliedMigrationCount = flyway.info().applied().length;

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection,
                    "SELECT current_setting('server_version_num')::integer / 10000"),
                    "The migration integration test must use PostgreSQL 19.");

            assertEquals(2, scalarInt(connection, """
                    SELECT count(*) FROM information_schema.tables
                    WHERE table_schema = current_schema()
                      AND table_name IN ('maintenance_breakdowns', 'maintenance_breakdown_events')
                    """));

            assertEquals(4, scalarInt(connection, """
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'ADMIN'
                      AND permission_code IN (
                        'maintenance:read', 'maintenance:report',
                        'maintenance:assign', 'maintenance:work'
                      )
                    """));

            assertEquals(0, scalarInt(connection, """
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'EMPLOYEE'
                      AND permission_code LIKE 'maintenance:%'
                    """));

            assertEquals(4, scalarInt(connection, """
                    SELECT count(*) FROM pg_constraint
                    WHERE conrelid = 'maintenance_breakdowns'::regclass
                      AND conname IN (
                        'ck_maintenance_repair_start',
                        'ck_maintenance_closed_at',
                        'ck_maintenance_repair_order',
                        'ck_maintenance_close_order'
                      )
                    """));

            assertEquals(3, scalarInt(connection, """
                    SELECT count(*) FROM pg_constraint
                    WHERE conname IN (
                      'maintenance_breakdowns_reported_by_account_id_fkey',
                      'maintenance_breakdowns_assigned_technician_employee_id_fkey',
                      'maintenance_breakdown_events_actor_account_id_fkey'
                    )
                    """));

            assertTrue(indexExists(connection, "ix_maintenance_events_breakdown_time"));

            assertEquals(2, scalarInt(connection, """
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'MAINTENANCE_TECHNICIAN'
                      AND permission_code IN ('maintenance:read', 'maintenance:work')
                    """));
            assertEquals(0, scalarInt(connection, """
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'MAINTENANCE_TECHNICIAN'
                      AND permission_code IN ('maintenance:report', 'maintenance:assign')
                    """));
        }

        var second = flyway.migrate();
        assertEquals(0, second.migrationsExecuted, "A second migration run must be a no-op.");
        assertEquals(appliedMigrationCount, flyway.info().applied().length);
        assertEquals(0, flyway.info().pending().length);
    }

    private static int scalarInt(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            assertTrue(result.next(), "Expected a row for query: " + sql);
            return result.getInt(1);
        }
    }

    private static boolean indexExists(Connection connection, String name) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(
                "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'public' AND indexname = ?)")) {
            statement.setString(1, name);
            try (ResultSet result = statement.executeQuery()) {
                assertTrue(result.next());
                return result.getBoolean(1);
            }
        }
    }
}
