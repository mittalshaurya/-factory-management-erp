package com.factoryerp.sales.integration;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Schema checks run only against the disposable PostgreSQL database supplied by CI. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
class SalesOrderSchemaIntegrationTest {

    @BeforeAll
    static void migrateDisposableDatabase() {
        Flyway.configure()
                .dataSource(System.getenv("ERP_MIGRATION_TEST_DB_URL"),
                        System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"),
                        System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"))
                .locations("classpath:db/migration")
                .cleanDisabled(true)
                .load()
                .migrate();
    }

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", () -> System.getenv("ERP_MIGRATION_TEST_DB_URL"));
        registry.add("spring.datasource.username", () -> System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"));
        registry.add("spring.datasource.password", () -> System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"));
        registry.add("spring.flyway.enabled", () -> true);
        registry.add("spring.jpa.hibernate.ddl-auto", () -> "none");
        registry.add("erp.bootstrap.admin.enabled", () -> false);
    }

    @Autowired private JdbcTemplate jdbc;

    @Test
    void salesOrderAndSpecificationVersionTablesExistWithAppendOnlyTriggers() {
        assertEquals(1, tableCount("sales_box_specifications"));
        assertEquals(1, tableCount("sales_box_specification_versions"));
        assertEquals(1, tableCount("sales_orders"));
        assertEquals(1, tableCount("sales_order_versions"));

        assertEquals(1, triggerCount("sales_box_specification_versions"));
        assertEquals(1, triggerCount("sales_order_versions"));
    }

    @Test
    void customerReturnLifecycleTablesAndAppendOnlyTriggersExist() {
        assertEquals(1, tableCount("sales_customer_returns"));
        assertEquals(1, tableCount("sales_customer_return_resolutions"));
        assertEquals(1, tableCount("warehouse_customer_return_receipts"));
        assertEquals(1, tableCount("quality_customer_return_inspections"));
        assertEquals(1, jdbc.queryForObject("""
                SELECT COUNT(*) FROM information_schema.columns
                WHERE table_schema = current_schema()
                  AND table_name = 'warehouse_finished_boxes'
                  AND column_name = 'customer_return_receipt_id'
                """, Integer.class));
        assertEquals(1, triggerCount("sales_customer_returns"));
        assertEquals(1, triggerCount("sales_customer_return_resolutions"));
        assertEquals(1, jdbc.queryForObject("""
                SELECT COUNT(*) FROM information_schema.columns
                WHERE table_schema = current_schema()
                  AND table_name = 'sales_customer_return_resolutions'
                  AND column_name = 'follow_up_dispatch_request_id'
                """, Integer.class));
        assertEquals(1, triggerCount("quality_customer_return_inspections"));
        String movementTypeConstraint = jdbc.queryForObject("""
                SELECT pg_get_constraintdef(oid)
                FROM pg_constraint
                WHERE conrelid = 'warehouse_stock_movements'::regclass
                  AND conname = 'warehouse_stock_movements_movement_type_check'
                """, String.class);
        assertTrue(movementTypeConstraint.contains("RETURN_IN"));
    }

    @Test
    void newSalesPermissionsAreGrantedOnlyToAdminAndSalesManager() {
        assertEquals(4, jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM role_permissions
                WHERE role_code = 'ADMIN'
                  AND permission_code IN (
                    'sales:specifications:read',
                    'sales:specifications:write',
                    'sales:orders:read',
                    'sales:orders:write'
                  )
                """, Integer.class));
        assertEquals(4, jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM role_permissions
                WHERE role_code = 'SALES_MANAGER'
                  AND permission_code IN (
                    'sales:specifications:read',
                    'sales:specifications:write',
                    'sales:orders:read',
                    'sales:orders:write'
                  )
                """, Integer.class));
    }

    @Test
    void boxSpecificationAttributesAreFlexibleJsonObjectsWithoutSeededFactoryMeasurements() {
        String columnType = jdbc.queryForObject("""
                SELECT data_type
                FROM information_schema.columns
                WHERE table_schema = current_schema()
                  AND table_name = 'sales_box_specification_versions'
                  AND column_name = 'attributes'
                """, String.class);
        assertTrue("jsonb".equalsIgnoreCase(columnType));
        assertEquals(0, jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_box_specifications", Integer.class));
    }

    private int tableCount(String tableName) {
        return jdbc.queryForObject("""
                SELECT COUNT(*) FROM information_schema.tables
                WHERE table_schema = current_schema() AND table_name = ?
                """, Integer.class, tableName);
    }

    private int triggerCount(String tableName) {
        return jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM pg_trigger trigger_row
                JOIN pg_class table_row ON table_row.oid = trigger_row.tgrelid
                JOIN pg_namespace schema_row ON schema_row.oid = table_row.relnamespace
                WHERE schema_row.nspname = current_schema()
                  AND table_row.relname = ?
                  AND NOT trigger_row.tgisinternal
                  AND trigger_row.tgname NOT LIKE 'erp_sync_%'
                """, Integer.class, tableName);
    }
}
