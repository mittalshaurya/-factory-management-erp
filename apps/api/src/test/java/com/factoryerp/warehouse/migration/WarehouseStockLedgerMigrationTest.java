package com.factoryerp.warehouse.migration;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Schema contract tests run only against the disposable PostgreSQL 19 CI database. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
class WarehouseStockLedgerMigrationTest {

    @Test
    void warehouseLedgerSchemaExistsAndIsIdempotent() throws Exception {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        Flyway flyway = Flyway.configure().dataSource(url, username, password)
                .locations("classpath:db/migration").cleanDisabled(true).load();
        flyway.migrate();

        try (Connection connection = DriverManager.getConnection(url, username, password)) {
            assertEquals(19, scalarInt(connection,
                    "SELECT current_setting('server_version_num')::integer / 10000"));
            for (String table : new String[]{"warehouse_inwards", "stock_reels",
                    "stock_movements", "stock_reservations", "stocktakes", "stocktake_lines"}) {
                assertTrue(scalarBoolean(connection,
                        "SELECT to_regclass('public." + table + "') IS NOT NULL"),
                        "Missing Warehouse table: " + table);
            }
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'uq_warehouse_inward_gr_line')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'uq_stock_movement_idempotency')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'uq_stock_reservation_idempotency')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'warehouse:read')"));
            assertTrue(scalarBoolean(connection,
                    "SELECT EXISTS (SELECT 1 FROM permissions WHERE code = 'warehouse:write')"));
            assertEquals(2, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'ADMIN' "
                            + "AND permission_code IN ('warehouse:read','warehouse:write')"));
            assertEquals(0, scalarInt(connection,
                    "SELECT COUNT(*) FROM role_permissions WHERE role_code = 'EMPLOYEE' "
                            + "AND permission_code IN ('warehouse:read','warehouse:write')"));
        }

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
