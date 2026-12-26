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

/** Verifies V28 machine and preventive-maintenance schema on disposable PostgreSQL. */
class MachineRegistryMigrationTest {
    @Test
    void createsCanonicalMachineRegistryAndMaintenanceScheduleSchema() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        assumeTrue(url != null && !url.isBlank(), "Disposable migration-test database is not configured.");
        assumeTrue(username != null && !username.isBlank(), "Migration-test username is not configured.");
        assumeTrue(password != null, "Migration-test password is not configured.");

        Flyway flyway = Flyway.configure().dataSource(url, username, password)
                .locations("classpath:db/migration").cleanDisabled(true).load();
        flyway.migrate();

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertTrue(tableExists(connection, "master_machines"));
            assertTrue(tableExists(connection, "maintenance_preventive_schedules"));
            assertTrue(tableExists(connection, "maintenance_preventive_inspections"));
            assertTrue(columnExists(connection, "maintenance_breakdowns", "machine_id"));
            assertTrue(constraintExists(connection, "fk_maintenance_breakdowns_machine"));
            assertTrue(constraintExists(connection, "ck_machine_inspection_result"));
            assertTrue(constraintExists(connection, "ck_machine_schedule_interval"));
            assertTrue(indexExists(connection, "uq_master_machines_code_ci"));
            assertTrue(indexExists(connection, "uq_master_machines_qr_payload"));
            assertTrue(indexExists(connection, "ix_maintenance_schedules_machine_due"));
            assertEquals(1, scalarInt(connection, """
                    SELECT COUNT(*) FROM permissions WHERE code = 'maintenance:schedule:manage'
                    """));
            assertEquals(1, scalarInt(connection, """
                    SELECT COUNT(*) FROM role_permissions
                    WHERE role_code = 'ADMIN' AND permission_code = 'maintenance:schedule:manage'
                    """));
            assertEquals(0, scalarInt(connection, """
                    SELECT COUNT(*) FROM role_permissions
                    WHERE role_code <> 'ADMIN' AND permission_code = 'maintenance:schedule:manage'
                    """));
            assertTrue(columnNullable(connection, "maintenance_breakdowns", "machine_id"),
                    "Legacy breakdown rows must remain valid without a machine registry match.");
        }

        flyway.migrate();
        assertEquals(0, flyway.info().pending().length);
    }

    private static int scalarInt(Connection connection, String sql) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            assertTrue(result.next());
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

    private static boolean columnExists(Connection connection, String table, String column) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement("""
                SELECT EXISTS (SELECT 1 FROM information_schema.columns
                               WHERE table_schema = 'public' AND table_name = ? AND column_name = ?)
                """)) {
            statement.setString(1, table);
            statement.setString(2, column);
            try (ResultSet result = statement.executeQuery()) {
                assertTrue(result.next());
                return result.getBoolean(1);
            }
        }
    }

    private static boolean columnNullable(Connection connection, String table, String column) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement("""
                SELECT is_nullable = 'YES' FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = ? AND column_name = ?
                """)) {
            statement.setString(1, table);
            statement.setString(2, column);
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
