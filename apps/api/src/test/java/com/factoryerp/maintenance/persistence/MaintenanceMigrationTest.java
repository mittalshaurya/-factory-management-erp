package com.factoryerp.maintenance.persistence;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;

import java.sql.DriverManager;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class MaintenanceMigrationTest {
    @Test
    void appliesV1AndV2OnDisposablePostgresAndKeepsEmployeeRoleUnchanged() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        assertNotNull(url, "CI must provide a disposable PostgreSQL database URL");
        assertNotNull(username, "CI must provide a disposable PostgreSQL username");
        assertNotNull(password, "CI must provide a disposable PostgreSQL password");

        Flyway flyway = Flyway.configure()
                .dataSource(url, username, password)
                .locations("classpath:db/migration")
                .load();

        var first = flyway.migrate();
        assertEquals(2, first.migrationsExecuted());

        try (var connection = DriverManager.getConnection(url, username, password);
             var statement = connection.createStatement()) {
            try (var result = statement.executeQuery("""
                    SELECT count(*) FROM information_schema.tables
                    WHERE table_schema = current_schema()
                      AND table_name IN ('maintenance_breakdowns', 'maintenance_breakdown_events')
                    """)) {
                assertTrue(result.next());
                assertEquals(2, result.getInt(1));
            }

            try (var result = statement.executeQuery("""
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'ADMIN'
                      AND permission_code IN (
                        'maintenance:read', 'maintenance:report',
                        'maintenance:assign', 'maintenance:work'
                      )
                    """)) {
                assertTrue(result.next());
                assertEquals(4, result.getInt(1));
            }

            try (var result = statement.executeQuery("""
                    SELECT count(*) FROM role_permissions
                    WHERE role_code = 'EMPLOYEE'
                      AND permission_code LIKE 'maintenance:%'
                    """)) {
                assertTrue(result.next());
                assertEquals(0, result.getInt(1));
            }

            try (var result = statement.executeQuery("""
                    SELECT count(*) FROM pg_constraint
                    WHERE conrelid = 'maintenance_breakdowns'::regclass
                      AND conname IN (
                        'ck_maintenance_repair_start',
                        'ck_maintenance_closed_at',
                        'ck_maintenance_repair_order',
                        'ck_maintenance_close_order'
                      )
                    """)) {
                assertTrue(result.next());
                assertEquals(4, result.getInt(1));
            }
        }

        var second = flyway.migrate();
        assertEquals(0, second.migrationsExecuted(), "A second migration run must be a no-op");
    }
}
