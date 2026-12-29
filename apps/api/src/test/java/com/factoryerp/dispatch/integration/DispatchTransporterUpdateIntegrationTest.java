package com.factoryerp.dispatch.integration;

import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.dispatch.persistence.DispatchTransporterUpdateRepository;
import com.factoryerp.dispatch.service.DispatchShipmentService;
import com.factoryerp.dispatch.service.DispatchTransporterUpdateService;
import com.factoryerp.integration.sales.SalesDispatchRequestPort;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.when;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
class DispatchTransporterUpdateIntegrationTest {

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        String url = schemaUrl(System.getenv("ERP_MIGRATION_TEST_DB_URL"), "dispatch_it");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");

        // Apply the versioned schema before the Spring context creates repositories.
        // This makes the integration test independent of test-class execution order.
        Flyway.configure()
                .dataSource(url, username, password)
                .locations("classpath:db/migration")
                .schemas("dispatch_it")
                .defaultSchema("dispatch_it")
                .cleanDisabled(true)
                .load()
                .migrate();

        registry.add("spring.datasource.url", () -> url);
        registry.add("spring.datasource.username", () -> username);
        registry.add("spring.datasource.password", () -> password);
        registry.add("spring.flyway.enabled", () -> true);
        registry.add("spring.flyway.schemas", () -> "dispatch_it");
        registry.add("spring.flyway.default-schema", () -> "dispatch_it");
        registry.add("spring.jpa.hibernate.ddl-auto", () -> "none");
        registry.add("erp.bootstrap.admin.enabled", () -> false);
    }

    private static String schemaUrl(String baseUrl, String schema) {
        return baseUrl + (baseUrl.contains("?") ? "&" : "?") + "currentSchema=" + schema;
    }

    @Autowired private DispatchShipmentService shipmentService;
    @Autowired private DispatchTransporterUpdateService updateService;
    @Autowired private DispatchShipmentRepository shipments;
    @Autowired private DispatchTransporterUpdateRepository updates;
    @Autowired private UserAccountRepository accounts;
    @Autowired private RoleRepository roles;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private JdbcTemplate jdbc;
    @MockitoBean private SalesDispatchRequestPort salesRequests;

    @Test
    void recordsAndListsTransporterDiscrepancyAfterFactoryExitWithAuditIdentity() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment(
                        "sales-request-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(),
                        "customer-1",
                        "product-1",
                        new BigDecimal("100"),
                        new BigDecimal("100"),
                        null), admin);

        Instant exitAt = Instant.parse("2026-12-22T10:00:00Z");
        jdbc.update("""
                UPDATE dispatch_shipments
                SET status = 'DISPATCH_COMPLETED',
                    transporter_reference = 'transporter-test',
                    factory_exit_at = ?
                WHERE id = ?
                """, Timestamp.from(exitAt), created.id());

        DispatchTransporterUpdateService.TransporterUpdateView recorded = updateService.record(
                created.id(),
                new DispatchTransporterUpdateService.RecordTransporterUpdate(
                        com.factoryerp.dispatch.persistence.DispatchTransporterUpdate.UpdateType.DISCREPANCY_REPORTED,
                        null,
                        "Agra",
                        exitAt.plusSeconds(3600),
                        new BigDecimal("2"),
                        "Two cartons reported damaged by transporter",
                        "evidence://transport-report-1"),
                admin.getId());

        assertEquals("DISCREPANCY_REPORTED", recorded.updateType());
        assertEquals("transporter-test", recorded.transporterReference());
        assertEquals(0, new BigDecimal("2.000").compareTo(recorded.discrepancyQuantity()));
        assertEquals(1, updateService.list(created.id()).size());
        assertEquals("DISCREPANCY_REPORTED",
                shipments.findById(created.id()).orElseThrow().getTransporterDeliveryStatus().name());
        assertTrue(updates.findAllByShipment_IdOrderByRecordedAtDesc(created.id()).stream()
                .allMatch(update -> update.getId() != null && update.getRecordedAt() != null));
    }

    @Test
    void refusesTransporterUpdatesBeforeDispatchCompletion() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment(
                        "sales-request-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(),
                        null,
                        null,
                        new BigDecimal("10"),
                        new BigDecimal("10"),
                        null), admin);

        assertThrows(IllegalStateException.class, () -> updateService.record(
                created.id(),
                new DispatchTransporterUpdateService.RecordTransporterUpdate(
                        com.factoryerp.dispatch.persistence.DispatchTransporterUpdate.UpdateType.STATUS_UPDATE,
                        "IN_TRANSIT",
                        null,
                        Instant.now(),
                        null,
                        null,
                        null),
                admin.getId()));
        assertTrue(updateService.list(created.id()).isEmpty());
    }

    @Test
    void assignsTransportWithImmutableShipmentSnapshotsAndRejectsReassignmentAfterStart() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment(
                        "sales-request-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(),
                        "customer-1",
                        "product-1",
                        new BigDecimal("25"),
                        new BigDecimal("25"),
                        null), admin);

        DispatchShipmentService.ShipmentView assigned = shipmentService.assignTransport(
                created.id(),
                new DispatchShipmentService.AssignTransport(
                        "transporter-test",
                        java.util.Map.of("name", "Test Transport Co."),
                        "vehicle-test",
                        java.util.Map.of("registration", "UP 00 AB 1234"),
                        "driver-test",
                        java.util.Map.of("name", "Test Driver")),
                admin.getId());

        assertEquals("transporter-test", assigned.transporterReference());
        assertEquals("UP 00 AB 1234", assigned.vehicleSnapshot().get("registration"));
        assertEquals("Test Driver", assigned.driverSnapshot().get("name"));

        jdbc.update("UPDATE dispatch_shipments SET status = 'READY_TO_LOAD' WHERE id = ?", assigned.id());
        assertThrows(IllegalStateException.class, () -> shipmentService.assignTransport(
                assigned.id(),
                new DispatchShipmentService.AssignTransport(
                        "another-transporter",
                        java.util.Map.of("name", "Another Co."),
                        "another-vehicle",
                        java.util.Map.of("registration", "UP 00 XY 9999"),
                        "another-driver",
                        java.util.Map.of("name", "Another Driver")),
                admin.getId()));
    }

    @Test
    void recordsOneDeliveryChallanAndPreventsReplacementOrPostStartChanges() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment(
                        "sales-request-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(),
                        "customer-1",
                        "product-1",
                        new BigDecimal("40"),
                        new BigDecimal("40"),
                        null), admin);

        DispatchShipmentService.ShipmentView recorded = shipmentService.recordDeliveryChallan(
                created.id(), "DC-2026-001", admin.getId());
        assertEquals("DC-2026-001", recorded.deliveryChallanReference());

        assertThrows(IllegalStateException.class, () -> shipmentService.recordDeliveryChallan(
                created.id(), "DC-2026-002", admin.getId()));

        jdbc.update("UPDATE dispatch_shipments SET status = 'READY_TO_LOAD' WHERE id = ?", created.id());
        assertThrows(IllegalStateException.class, () -> shipmentService.recordDeliveryChallan(
                created.id(), "DC-2026-001", admin.getId()));
    }

    @Test
    void cancelsBeforeLoadingOnlyWithSalesAndWarehouseReferences() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment("sales-cancel-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(), null, null,
                        new BigDecimal("12"), new BigDecimal("12"), null), admin);
        assertThrows(IllegalArgumentException.class, () -> shipmentService.cancel(created.id(),
                new DispatchShipmentService.CancelShipment("SALES-CANCEL-1", null, null), admin.getId(), "ADMIN"));
        DispatchShipmentService.ShipmentView cancelled = shipmentService.cancel(created.id(),
                new DispatchShipmentService.CancelShipment("SALES-CANCEL-1", "WH-RELEASE-1", null), admin.getId(), "ADMIN");
        assertEquals("CANCELLED", cancelled.status());
        assertThrows(IllegalStateException.class, () -> shipmentService.cancel(created.id(),
                new DispatchShipmentService.CancelShipment("SALES-CANCEL-1", "WH-RELEASE-1", null), admin.getId(), "ADMIN"));
    }

    @Test
    void requiresAdminReasonForInProgressCancellation() {
        UserAccount admin = adminAccount();
        DispatchShipmentService.ShipmentView created = createShipment(new DispatchShipmentService.CreateShipment("sales-inprogress-" + UUID.randomUUID(),
                        "sales-order-" + UUID.randomUUID(), null, null,
                        new BigDecimal("12"), new BigDecimal("12"), null), admin);
        jdbc.update("UPDATE dispatch_shipments SET status = 'LOADING' WHERE id = ?", created.id());
        assertThrows(org.springframework.security.access.AccessDeniedException.class, () -> shipmentService.cancel(created.id(),
                new DispatchShipmentService.CancelShipment(null, null, "Stop loading"), admin.getId(), "DISPATCH"));
        DispatchShipmentService.ShipmentView cancelled = shipmentService.cancel(created.id(),
                new DispatchShipmentService.CancelShipment(null, null, "Stop loading due to safety issue"), admin.getId(), "ADMIN");
        assertEquals("CANCELLED", cancelled.status());
    }

    private DispatchShipmentService.ShipmentView createShipment(
            DispatchShipmentService.CreateShipment command, UserAccount admin) {
        UUID requestId = UUID.randomUUID();
        SalesDispatchRequestPort.DispatchRequestSnapshot request =
                new SalesDispatchRequestPort.DispatchRequestSnapshot(
                        requestId,
                        command.salesDispatchRequestReference(),
                        UUID.randomUUID(),
                        command.salesOrderReference(),
                        command.customerReference(),
                        "Test Customer",
                        command.productReference(),
                        null,
                        command.orderQuantity(),
                        command.plannedShipmentQuantity(),
                        "BOX",
                        "ASSIGNED",
                        null,
                        null);
        when(salesRequests.findRequest(requestId)).thenReturn(Optional.of(request));
        return shipmentService.createFromSalesRequest(
                requestId, command.approvalReason(), admin.getId(), "ADMIN");
    }

    private UserAccount adminAccount() {
        String suffix = UUID.randomUUID().toString().replace("-", "");
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount account = new UserAccount(
                null,
                adminRole,
                "dispatch-it-admin-" + suffix,
                passwordEncoder.encode("Integration-Test-Password-25!"));
        return accounts.saveAndFlush(account);
    }
}
