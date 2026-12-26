package com.factoryerp.maintenance.migration;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Savepoint;
import java.sql.SQLException;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

/** Verifies V28 machine/preventive-maintenance and V29 attachment metadata on disposable PostgreSQL. */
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
            assertTrue(tableExists(connection, "maintenance_machine_attachments"));
            assertTrue(columnExists(connection, "maintenance_breakdowns", "machine_id"));
            assertTrue(constraintExists(connection, "fk_maintenance_breakdowns_machine"));
            assertTrue(constraintExists(connection, "ck_machine_inspection_result"));
            assertTrue(constraintExists(connection, "ck_machine_schedule_interval"));
            assertTrue(constraintExists(connection, "uq_maintenance_breakdowns_id_machine"));
            assertTrue(constraintExists(connection, "fk_maintenance_attachment_breakdown_machine"));
            assertTrue(constraintExists(connection, "uq_maintenance_machine_attachment_storage_key"));
            assertTrue(constraintExists(connection, "ck_maintenance_attachment_size"));
            assertTrue(constraintExists(connection, "ck_maintenance_attachment_checksum"));
            assertTrue(indexExists(connection, "uq_master_machines_code_ci"));
            assertTrue(indexExists(connection, "uq_master_machines_qr_payload"));
            assertTrue(indexExists(connection, "ix_maintenance_schedules_machine_due"));
            assertTrue(indexExists(connection, "ix_maintenance_machine_attachments_machine_uploaded"));
            assertTrue(indexExists(connection, "ix_maintenance_machine_attachments_breakdown"));
            assertTrue(indexExists(connection, "ix_maintenance_machine_attachments_uploader"));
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

            assertTrue(columnExists(connection, "maintenance_machine_attachments", "machine_id"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "breakdown_id"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "storage_object_key"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "original_filename"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "detected_media_type"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "size_bytes"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "sha256_checksum"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "uploader_account_id"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "encryption_key_version"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "archived_at"));
            assertTrue(columnExists(connection, "maintenance_machine_attachments", "archived_by_account_id"));
            assertEquals(0, scalarInt(connection, """
                    SELECT COUNT(*) FROM information_schema.columns
                    WHERE table_schema = 'public'
                      AND table_name = 'maintenance_machine_attachments'
                      AND column_name IN ('file_content', 'binary_content', 'filesystem_path',
                                          'absolute_path', 'encryption_key')
                    """));
            assertSameMachineBreakdownLinkIsEnforced(connection);
        }

        flyway.migrate();
        assertEquals(0, flyway.info().pending().length);
    }

    private static void assertSameMachineBreakdownLinkIsEnforced(Connection connection) throws Exception {
        connection.setAutoCommit(false);
        UUID accountId = UUID.randomUUID();
        UUID machineA = UUID.randomUUID();
        UUID machineB = UUID.randomUUID();
        UUID breakdownA = UUID.randomUUID();

        try {
            try (PreparedStatement statement = connection.prepareStatement("""
                    INSERT INTO user_accounts (id, role_code, username, password_hash)
                    VALUES (?, 'ADMIN', ?, 'migration-test-hash')
                    """)) {
                statement.setObject(1, accountId);
                statement.setString(2, "migration-test-" + accountId);
                statement.executeUpdate();
            }
            insertMachine(connection, machineA, accountId);
            insertMachine(connection, machineB, accountId);
            try (PreparedStatement statement = connection.prepareStatement("""
                    INSERT INTO maintenance_breakdowns
                        (id, machine_reference, problem_description, reported_by_account_id, machine_id)
                    VALUES (?, 'MACHINE-A', 'Migration test breakdown', ?, ?)
                    """)) {
                statement.setObject(1, breakdownA);
                statement.setObject(2, accountId);
                statement.setObject(3, machineA);
                statement.executeUpdate();
            }

            // A machine-level attachment with no breakdown is valid.
            insertAttachment(connection, UUID.randomUUID(), machineB, null, accountId,
                    "migration-test-object-null-breakdown");

            // A breakdown link to another machine must fail at the database FK.
            Savepoint savepoint = connection.setSavepoint();
            SQLException failure = assertThrows(SQLException.class, () ->
                    insertAttachment(connection, UUID.randomUUID(), machineB, breakdownA, accountId,
                            "migration-test-object-cross-machine"));
            assertEquals("23503", failure.getSQLState(),
                    "Cross-machine attachment must be rejected by the composite foreign key.");
            connection.rollback(savepoint);

            // A breakdown belonging to the same machine is valid.
            insertAttachment(connection, UUID.randomUUID(), machineA, breakdownA, accountId,
                    "migration-test-object-same-machine");
            connection.rollback();
        } finally {
            connection.setAutoCommit(true);
        }
    }

    private static void insertMachine(Connection connection, UUID machineId, UUID accountId) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement("""
                INSERT INTO master_machines
                    (id, machine_code, name, machine_type, qr_payload,
                     created_by_account_id, updated_by_account_id)
                VALUES (?, ?, ?, 'MIGRATION_TEST', ?, ?, ?)
                """)) {
            statement.setObject(1, machineId);
            statement.setString(2, "TEST-" + machineId);
            statement.setString(3, "Migration test machine");
            statement.setString(4, UUID.randomUUID().toString());
            statement.setObject(5, accountId);
            statement.setObject(6, accountId);
            statement.executeUpdate();
        }
    }

    private static void insertAttachment(Connection connection, UUID id, UUID machineId, UUID breakdownId,
                                         UUID accountId, String storageKey) throws Exception {
        try (PreparedStatement statement = connection.prepareStatement("""
                INSERT INTO maintenance_machine_attachments
                    (id, machine_id, breakdown_id, storage_object_key, original_filename,
                     detected_media_type, size_bytes, sha256_checksum, uploader_account_id,
                     encryption_key_version)
                VALUES (?, ?, ?, ?, 'test.jpg', 'image/jpeg', 128, repeat('a', 64), ?, 'key-v1')
                """)) {
            statement.setObject(1, id);
            statement.setObject(2, machineId);
            statement.setObject(3, breakdownId);
            statement.setString(4, storageKey);
            statement.setObject(5, accountId);
            statement.executeUpdate();
        }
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
