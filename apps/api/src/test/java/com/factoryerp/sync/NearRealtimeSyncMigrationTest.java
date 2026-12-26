package com.factoryerp.sync;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

class NearRealtimeSyncMigrationTest {
    @Test
    void capturesTransactionalRowChangesAndAppliesInboundEventsIdempotently() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        assumeTrue(url != null && !url.isBlank(), "Disposable PostgreSQL migration DB is required.");
        assumeTrue(username != null && !username.isBlank(), "Migration-test username is required.");
        assumeTrue(password != null, "Migration-test password is required.");

        Flyway flyway = Flyway.configure().dataSource(url, username, password)
                .locations("classpath:db/migration").cleanDisabled(true).load();
        flyway.migrate();

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection,
                    "SELECT current_setting('server_version_num')::integer / 10000"));
            assertTrue(tableExists(connection, "erp_sync_outbox"));
            assertTrue(tableExists(connection, "erp_sync_inbox"));
            assertTrue(tableExists(connection, "erp_sync_table_registry"));
            assertTrue(tableExists(connection, "erp_sync_sender_lease"));
            assertTrue(tableExists(connection, "erp_sync_node_mode"));
            assertEquals(1, scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_node_mode WHERE singleton AND NOT read_only"));
            assertTrue(scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_table_registry") > 20);
            assertEquals(scalarInt(connection, """
                    SELECT COUNT(*) FROM information_schema.tables
                    WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
                      AND table_name NOT IN ('erp_sync_outbox', 'erp_sync_inbox',
                                             'erp_sync_sender_lease', 'erp_sync_node_mode', 'erp_sync_table_registry', 'flyway_schema_history')
                    """), scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_table_registry"));
            assertEquals(scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_table_registry"),
                    scalarInt(connection, """
                    SELECT COUNT(*) FROM pg_trigger
                    WHERE tgname = 'erp_sync_capture_changes' AND NOT tgisinternal
                    """));
            assertEquals(scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_table_registry"),
                    scalarInt(connection, """
                    SELECT COUNT(*) FROM pg_trigger
                    WHERE tgname = 'erp_sync_guard_read_only' AND NOT tgisinternal
                    """));
            assertEquals(scalarInt(connection, "SELECT COUNT(*) FROM erp_sync_table_registry"),
                    scalarInt(connection, """
                    SELECT COUNT(*) FROM pg_trigger
                    WHERE tgname = 'erp_sync_guard_truncate' AND NOT tgisinternal
                    """));
            assertTrue(scalarBoolean(connection, """
                    SELECT EXISTS (SELECT 1 FROM erp_sync_table_registry
                                   WHERE table_name = 'user_accounts')
                    """));

            try (var createProbe = connection.createStatement()) {
                createProbe.execute("CREATE TABLE sync_truncate_probe (id UUID PRIMARY KEY)");
                createProbe.execute("SELECT erp_sync_register_table('public.sync_truncate_probe'::regclass)");
            }

            UUID localId = UUID.randomUUID();
            try (PreparedStatement insert = connection.prepareStatement("""
                    INSERT INTO departments (id, code, name) VALUES (?, ?, ?)
                    """)) {
                insert.setObject(1, localId);
                insert.setString(2, "SYNC-LOCAL-" + localId);
                insert.setString(3, "Local sync test");
                insert.executeUpdate();
            }
            try (PreparedStatement update = connection.prepareStatement("""
                    UPDATE departments SET name = 'Local sync test updated' WHERE id = ?
                    """)) {
                update.setObject(1, localId);
                assertEquals(1, update.executeUpdate());
            }
            try (PreparedStatement delete = connection.prepareStatement("""
                    DELETE FROM departments WHERE id = ?
                    """)) {
                delete.setObject(1, localId);
                assertEquals(1, delete.executeUpdate());
            }
            try (PreparedStatement count = connection.prepareStatement("""
                    SELECT COUNT(*) FROM erp_sync_outbox
                    WHERE table_name = 'departments' AND primary_key ->> 'id' = ?
                    """)) {
                count.setString(1, localId.toString());
                try (ResultSet result = count.executeQuery()) {
                    assertTrue(result.next());
                    assertEquals(3, result.getInt(1));
                }
            }

            connection.setAutoCommit(false);
            try {
                java.sql.Savepoint truncateSavepoint = connection.setSavepoint();
                SQLException truncateFailure = assertThrows(SQLException.class, () -> {
                    try (var truncate = connection.createStatement()) {
                        truncate.execute("TRUNCATE TABLE sync_truncate_probe");
                    }
                });
                assertEquals("0A000", truncateFailure.getSQLState());
                assertTrue(truncateFailure.getMessage().contains("TRUNCATE is disabled for replicated ERP tables"));
                connection.rollback(truncateSavepoint);

                try (PreparedStatement mode = connection.prepareStatement(
                        "UPDATE erp_sync_node_mode SET read_only = TRUE WHERE singleton = TRUE")) {
                    assertEquals(1, mode.executeUpdate());
                }
                java.sql.Savepoint guardSavepoint = connection.setSavepoint();
                UUID blockedId = UUID.randomUUID();
                try (PreparedStatement blocked = connection.prepareStatement(
                        "INSERT INTO departments (id, code, name) VALUES (?, ?, ?)")) {
                    blocked.setObject(1, blockedId);
                    blocked.setString(2, "SYNC-BLOCKED-" + blockedId);
                    blocked.setString(3, "Must not be written locally on replica");
                    SQLException denied = assertThrows(SQLException.class, blocked::executeUpdate);
                    assertEquals("25006", denied.getSQLState());
                }
                connection.rollback(guardSavepoint);
                UUID remoteId = UUID.randomUUID();
                UUID eventId = UUID.randomUUID();
                UUID sourceNodeId = UUID.randomUUID();
            String primaryKey = "{\"id\":\"" + remoteId + "\"}";
            String row = "{\"id\":\"" + remoteId + "\",\"code\":\"SYNC-REMOTE-" + remoteId
                    + "\",\"name\":\"Inbound sync test\",\"active\":true}";
            long beforeInbound = scalarLong(connection, "SELECT COUNT(*) FROM erp_sync_outbox");
            boolean firstApply;
            boolean duplicateApply;
            try (PreparedStatement apply = connection.prepareStatement("""
                    SELECT erp_sync_apply_event(?, ?, 'public', 'departments', 'I',
                                                ?::jsonb, ?::jsonb)
                    """)) {
                apply.setObject(1, eventId);
                apply.setObject(2, sourceNodeId);
                apply.setString(3, primaryKey);
                apply.setString(4, row);
                try (ResultSet result = apply.executeQuery()) {
                    assertTrue(result.next());
                    firstApply = result.getBoolean(1);
                }
                try (ResultSet result = apply.executeQuery()) {
                    assertTrue(result.next());
                    duplicateApply = result.getBoolean(1);
                }
            }
            assertTrue(firstApply);
            assertFalse(duplicateApply);
            try (PreparedStatement count = connection.prepareStatement(
                    "SELECT COUNT(*) FROM departments WHERE id = ?")) {
                count.setObject(1, remoteId);
                try (ResultSet result = count.executeQuery()) {
                    assertTrue(result.next());
                    assertEquals(1, result.getInt(1));
                }
            }
            assertEquals(beforeInbound, scalarLong(connection, "SELECT COUNT(*) FROM erp_sync_outbox"),
                    "Inbound replicated writes must not create outbound echo events.");
            try (PreparedStatement count = connection.prepareStatement(
                    "SELECT COUNT(*) FROM erp_sync_inbox WHERE event_id = ?")) {
                count.setObject(1, eventId);
                try (ResultSet result = count.executeQuery()) {
                    assertTrue(result.next());
                    assertEquals(1, result.getInt(1));
                }
            }

                java.sql.Savepoint schemaMismatchSavepoint = connection.setSavepoint();
                UUID mismatchEventId = UUID.randomUUID();
                UUID mismatchRowId = UUID.randomUUID();
                try (PreparedStatement mismatch = connection.prepareStatement("""
                        SELECT erp_sync_apply_event(?, ?, 'public', 'departments', 'I',
                                                    ?::jsonb, ?::jsonb)
                        """)) {
                    mismatch.setObject(1, mismatchEventId);
                    mismatch.setObject(2, sourceNodeId);
                    mismatch.setString(3, "{\"id\":\"" + mismatchRowId + "\"}");
                    mismatch.setString(4, "{\"id\":\"" + mismatchRowId
                            + "\",\"code\":\"SYNC-MISMATCH\",\"name\":\"Mismatch\",\"unexpected_column\":true}");
                    SQLException mismatchFailure = assertThrows(SQLException.class, mismatch::executeQuery);
                    assertTrue(mismatchFailure.getMessage().contains("columns absent from the destination schema"));
                }
                connection.rollback(schemaMismatchSavepoint);

                String sanitized = scalarString(connection, """
                        SELECT erp_sync_sanitize_row(
                            '{"access_token":"omit","password":"omit","profile":{"api_key":"omit","password_hash":"nested-hash","label":"keep"},"password_hash":"hashed"}'::jsonb
                        )::text
                        """);
                assertFalse(sanitized.contains("access_token"));
                assertFalse(sanitized.contains("\"password\""));
                assertFalse(sanitized.contains("api_key"));
                assertTrue(sanitized.contains("password_hash"));
                assertTrue(sanitized.contains("hashed"));
                assertFalse(sanitized.contains("nested-hash"));
                assertTrue(sanitized.contains("keep"));
            } finally {
                connection.rollback();
                connection.setAutoCommit(true);
                try (var cleanup = connection.createStatement()) {
                    cleanup.execute("DROP TABLE IF EXISTS sync_truncate_probe");
                    cleanup.execute("DELETE FROM erp_sync_table_registry WHERE table_name = 'sync_truncate_probe'");
                }
            }
        }
        assertEquals("30", flyway.info().current().getVersion().getVersion());
        assertEquals(0, flyway.info().pending().length);
    }

    private static int scalarInt(Connection c, String sql) throws Exception {
        try (PreparedStatement s = c.prepareStatement(sql); ResultSet r = s.executeQuery()) {
            assertTrue(r.next()); return r.getInt(1);
        }
    }
    private static long scalarLong(Connection c, String sql) throws Exception {
        try (PreparedStatement s = c.prepareStatement(sql); ResultSet r = s.executeQuery()) {
            assertTrue(r.next()); return r.getLong(1);
        }
    }
    private static boolean scalarBoolean(Connection c, String sql) throws Exception {
        try (PreparedStatement s = c.prepareStatement(sql); ResultSet r = s.executeQuery()) {
            assertTrue(r.next()); return r.getBoolean(1);
        }
    }
    private static String scalarString(Connection c, String sql) throws Exception {
        try (PreparedStatement s = c.prepareStatement(sql); ResultSet r = s.executeQuery()) {
            assertTrue(r.next()); return r.getString(1);
        }
    }
    private static boolean tableExists(Connection c, String table) throws Exception {
        try (PreparedStatement s = c.prepareStatement("SELECT to_regclass(?) IS NOT NULL")) {
            s.setString(1, "public." + table);
            try (ResultSet r = s.executeQuery()) { assertTrue(r.next()); return r.getBoolean(1); }
        }
    }
}
