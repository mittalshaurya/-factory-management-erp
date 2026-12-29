package com.factoryerp.maintenance.migration;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

/** Verifies the additive Maintenance migration on the disposable PostgreSQL CI service. */
class MaintenanceMigrationTest {

    @Test
    void appliesMaintenanceSchemaAndTechnicianRoleWithOwnershipConstraintsAndIsIdempotent() throws Exception {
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

        flyway.migrate();
        int appliedMigrationCount = flyway.info().applied().length;

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection,
                    "SELECT current_setting('server_version_num')::integer / 10000"));
            assertTrue(tableExists(connection, "maintenance_breakdowns"));
            assertTrue(tableExists(connection, "maintenance_breakdown_events"));
            assertTrue(constraintExists(connection, "ck_maintenance_repair_start"));
            assertTrue(constraintExists(connection, "ck_maintenance_closed_at"));
            assertTrue(constraintExists(connection, "ck_maintenance_repair_order"));
            assertTrue(indexExists(connection, "ix_maintenance_breakdowns_status_reported"));
            assertTrue(indexExists(connection, "ix_maintenance_events_breakdown_time"));
            assertEquals(3, scalarInt(connection,
                    "SELECT COUNT(*) FROM information_schema.table_constraints "
                            + "WHERE constraint_name IN "
                            + "('maintenance_breakdowns_reported_by_account_id_fkey', "
                            + "'maintenance_breakdowns_assigned_technician_employee_id_fkey', "
                            + "'maintenance_breakdown_events_actor_account_id_fkey')"));
            assertEquals(4, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'ADMIN' "
                            + "AND permission_code LIKE 'maintenance:%'"));
            assertEquals(0, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' "
                            + "AND permission_code LIKE 'maintenance:%'"));

            assertEquals(2, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'MAINTENANCE_TECHNICIAN'"));

            assertTrue(appliedMigrationCount >= 13);
        }

        flyway.migrate();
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

    private static boolean tableExists(Connection connection, String name) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement("SELECT to_regclass(?) IS NOT NULL")) {
            statement.setString(1, "public." + name);
            try (ResultSet result = statement.executeQuery()) {
                assertTrue(result.next());
                return result.getBoolean(1);
            }
        }
    }

    private static boolean constraintExists(Connection connection, String name) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(
                "SELECT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = ?)")) {
            statement.setString(1, name);
            try (ResultSet result = statement.executeQuery()) {
                assertTrue(result.next());
                return result.getBoolean(1);
            }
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
