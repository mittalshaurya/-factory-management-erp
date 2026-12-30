package com.factoryerp.production.integration;

import com.factoryerp.audit.AuditEventRepository;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.domain.Department;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.employee.repository.DepartmentRepository;
import com.factoryerp.common.ConflictException;
import com.factoryerp.production.domain.CorrugatedWipMovement;
import com.factoryerp.production.repository.CorrugatedWipMovementRepository;
import com.factoryerp.production.repository.CorrugatedWipBalanceRepository;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import com.factoryerp.production.repository.ProductionBundleRepository;
import com.factoryerp.production.repository.ProductionReworkRepository;
import com.factoryerp.production.repository.ProductionStageRecordRepository;
import com.factoryerp.production.service.ProductionService;
import com.factoryerp.sales.domain.CustomerCategory;
import com.factoryerp.sales.service.SalesOrderService;
import com.factoryerp.warehouse.service.WarehouseService;
import org.springframework.jdbc.core.JdbcTemplate;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeAll;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.hamcrest.Matchers.containsString;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class ProductionManagementIntegrationTest {

    @BeforeAll
    static void migrateDisposableSchemaBeforeSpringContextStarts() {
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

    @Autowired private MockMvc mockMvc;
    @Autowired private ProductionService production;
    @Autowired private ProductionJobCardRepository jobs;
    @Autowired private CorrugatedWipBalanceRepository balances;
    @Autowired private CorrugatedWipMovementRepository movements;
    @Autowired private ProductionStageRecordRepository stages;
    @Autowired private ProductionBundleRepository bundles;
    @Autowired private ProductionReworkRepository reworks;
    @Autowired private AuditEventRepository audits;
    @Autowired private UserAccountRepository accounts;
    @Autowired private EmployeeRepository employees;
    @Autowired private DepartmentRepository departments;
    @Autowired private RoleRepository roles;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private JdbcTemplate jdbc;
    @Autowired private SalesOrderService salesOrders;
    @Autowired private WarehouseService warehouse;

    private final List<UUID> fixtureUnitIds = new ArrayList<>();
    private final List<UUID> fixtureItemIds = new ArrayList<>();
    private final List<UUID> fixtureLocationIds = new ArrayList<>();


    @AfterEach
    void cleanDisposableProductionFixtures() {
        audits.deleteAllInBatch();
        reworks.deleteAllInBatch();
        bundles.deleteAllInBatch();
        stages.deleteAllInBatch();
        movements.deleteAllInBatch();
        balances.deleteAllInBatch();
        jobs.deleteAllInBatch();
        // Sales version tables are intentionally append-only (DELETE triggers).
        // The disposable PostgreSQL suite truncates only the related Sales fixture
        // tables together so test cleanup does not weaken those immutability rules.
        jdbc.execute("TRUNCATE TABLE sales_dispatch_requests, sales_order_versions, sales_orders, "
                + "sales_box_specification_versions, sales_box_specifications, sales_customers CASCADE");
        for (UUID itemId : fixtureItemIds) {
            jdbc.update("DELETE FROM warehouse_stock_movements WHERE item_id = ?", itemId);
            jdbc.update("DELETE FROM warehouse_stock_reels WHERE item_id = ?", itemId);
            jdbc.update("DELETE FROM warehouse_inwards WHERE item_id = ?", itemId);
            jdbc.update("DELETE FROM items WHERE id = ?", itemId);
        }
        fixtureItemIds.clear();
        fixtureLocationIds.forEach(id -> jdbc.update("DELETE FROM storage_locations WHERE id = ?", id));
        fixtureLocationIds.clear();
        fixtureUnitIds.forEach(id -> jdbc.update("DELETE FROM units_of_measure WHERE id = ?", id));
        fixtureUnitIds.clear();
        accounts.deleteAllInBatch();
    }

    @Test
    void jobCardInitializesWipAndCorrectionsAreLinkedAtomicAndAudited() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-it-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();

        String jobNumber = "P-IT-" + UUID.randomUUID().toString().substring(0, 12);
        var order = createSalesOrderFixture(actorId);
        var job = production.createJobCard(jobNumber, order.id(), new BigDecimal("100"), actorId);
        assertEquals(0, production.currentWip(job.getId()).compareTo(BigDecimal.ZERO));
        issueBomMaterials(job.getId(), actorId);
        production.confirmMaterialReady(job.getId(), actorId);
        assertThrows(ConflictException.class, () -> production.receiveCorrugatedWip(job.getId(),
                new BigDecimal("100"), "SHEETS", "PALLET-TEST", "Too early", actorId));
        production.recordStage(job.getId(), com.factoryerp.production.domain.ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 20), "CORR-1", "DAY", new BigDecimal("100"),
                new BigDecimal("100"), BigDecimal.ZERO, "SHEETS", actorId);
        production.receiveCorrugatedWip(job.getId(), new BigDecimal("100"), "SHEETS",
                "PALLET-TEST", "Initial receipt", actorId);
        production.issueWip(job.getId(), new BigDecimal("30"), "SHEETS",
                "PRINTER-1", "DAY", "Printing issue", actorId);
        assertEquals(new BigDecimal("70.000"), production.currentWip(job.getId()));

        CorrugatedWipMovement issue = movements.findByJobCardIdOrderByOccurredAtDesc(job.getId()).stream()
                .filter(m -> m.getMovementType().equals("PRINTING_SLOTTING_ISSUE")).findFirst().orElseThrow();
        CorrugatedWipMovement receipt = movements.findByJobCardIdOrderByOccurredAtDesc(job.getId()).stream()
                .filter(m -> m.getMovementType().equals("CORRUGATION_RECEIPT")).findFirst().orElseThrow();
        assertThrows(ConflictException.class,
                () -> production.reverseWipMovement(receipt.getId(), "Cannot remove consumed sheets", actorId));
        assertEquals(new BigDecimal("70.000"), production.currentWip(job.getId()));
        CorrugatedWipMovement issueReversal = production.reverseWipMovement(issue.getId(),
                "Wrong quantity entered", actorId);
        assertEquals(issue.getId(), issueReversal.getReversalOfMovementId());
        assertEquals(new BigDecimal("100.000"), production.currentWip(job.getId()));

        CorrugatedWipMovement receiptReversal = production.reverseWipMovement(receipt.getId(),
                "Receipt duplicated", actorId);
        assertEquals(receipt.getId(), receiptReversal.getReversalOfMovementId());
        assertEquals(BigDecimal.ZERO.setScale(3), production.currentWip(job.getId()));
        assertThrows(ConflictException.class,
                () -> production.reverseWipMovement(issue.getId(), "Duplicate correction", actorId));
        assertEquals(4, movements.findByJobCardIdOrderByOccurredAtDesc(job.getId()).size());
        assertTrue(audits.findAll().stream().anyMatch(a -> a.getAction().equals("WIP_REVERSAL")));
    }

    @Test
    void employeeWithoutProductionPermissionCannotReadProductionJobCards() throws Exception {
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();
        String password = "Production-Read-Test-25!";
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        String username = "production-no-access-" + suffix;
        Department department = departments.findByCodeAndActiveTrue("PRODUCTION").orElseThrow();
        Employee employeeRecord = employees.saveAndFlush(new Employee(
                "PR-" + suffix, "Production Permission Test " + suffix, "Test address",
                null, null, "Operator", department, LocalDate.of(2020, 1, 1)));
        UserAccount employee = new UserAccount(employeeRecord, employeeRole, username, passwordEncoder.encode(password));
        employee.changePassword(passwordEncoder.encode(password));
        accounts.saveAndFlush(employee);

        MvcResult login = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn();
        MockHttpSession session = (MockHttpSession) login.getRequest().getSession(false);

        mockMvc.perform(get("/api/production/job-cards").session(session))
                .andExpect(status().isForbidden());
    }

    @Test
    void dailyOutputUsesTheActualOperationDateAndKeepsUnitsSeparate() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-report-it-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();
        var order = createSalesOrderFixture(actorId);
        var job = production.createJobCard("P-REPORT-" + UUID.randomUUID().toString().substring(0, 12),
                order.id(), new BigDecimal("100"), actorId);
        issueBomMaterials(job.getId(), actorId);
        production.confirmMaterialReady(job.getId(), actorId);
        LocalDate operationDate = LocalDate.of(2026, 12, 20);
        production.recordStage(job.getId(), com.factoryerp.production.domain.ProductionStage.CORRUGATION,
                operationDate, "CORR-1", "DAY", new BigDecimal("100"), new BigDecimal("95"),
                new BigDecimal("5"), "SHEETS", actorId);

        var report = production.dailyOutput(operationDate);
        assertEquals(1, report.size());
        assertEquals(operationDate, report.getFirst().getOperationDate());
        assertEquals(0, new BigDecimal("95").compareTo(report.getFirst().getOutputQuantity()));
        assertEquals("SHEETS", report.getFirst().getUnit());
    }

    @Test
    void bundlingRequiresPastingAndReworkMustUseTheJobCardUnit() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-routing-it-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();
        var order = createSalesOrderFixture(actorId);
        var job = production.createJobCard("P-ROUTE-" + UUID.randomUUID().toString().substring(0, 12),
                order.id(), new BigDecimal("100"), actorId);
        issueBomMaterials(job.getId(), actorId);
        production.confirmMaterialReady(job.getId(), actorId);

        assertThrows(ConflictException.class, () -> production.recordBundles(job.getId(), 1, actorId));
        assertThrows(IllegalArgumentException.class,
                () -> production.recordRework(job.getId(), "DEFECT-1", "HOLD-1",
                        new BigDecimal("5"), "BOXES", 1, null, actorId));
    }

    @Test
    void printingIssueCannotBeReversedAfterPrintingHasBeenRecorded() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-consumed-it-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();
        var order = createSalesOrderFixture(actorId);
        var job = production.createJobCard("P-CONSUMED-" + UUID.randomUUID().toString().substring(0, 12),
                order.id(), new BigDecimal("100"), actorId);
        issueBomMaterials(job.getId(), actorId);
        production.confirmMaterialReady(job.getId(), actorId);
        production.recordStage(job.getId(), com.factoryerp.production.domain.ProductionStage.CORRUGATION,
                LocalDate.of(2026, 12, 20), "CORR-1", "DAY", new BigDecimal("100"),
                new BigDecimal("100"), BigDecimal.ZERO, "SHEETS", actorId);
        production.receiveCorrugatedWip(job.getId(), new BigDecimal("100"), "SHEETS",
                "PALLET-TEST", "Initial receipt", actorId);
        assertThrows(ConflictException.class, () -> production.recordStage(job.getId(),
                com.factoryerp.production.domain.ProductionStage.PRINTING_SLOTTING,
                LocalDate.of(2026, 12, 20), "PRINTER-1", "DAY", BigDecimal.ONE,
                BigDecimal.ONE, BigDecimal.ZERO, "SHEETS", actorId));
        production.issueWip(job.getId(), new BigDecimal("20"), "SHEETS",
                "PRINTER-1", "DAY", "Printing issue", actorId);
        CorrugatedWipMovement issue = movements.findByJobCardIdOrderByOccurredAtDesc(job.getId()).stream()
                .filter(m -> m.getMovementType().equals("PRINTING_SLOTTING_ISSUE")).findFirst().orElseThrow();
        assertThrows(ConflictException.class, () -> production.recordStage(job.getId(),
                com.factoryerp.production.domain.ProductionStage.PRINTING_SLOTTING,
                LocalDate.of(2026, 12, 20), "PRINTER-1", "DAY", new BigDecimal("21"),
                new BigDecimal("20"), BigDecimal.ONE, "SHEETS", actorId));
        production.recordStage(job.getId(), com.factoryerp.production.domain.ProductionStage.PRINTING_SLOTTING,
                LocalDate.of(2026, 12, 20), "PRINTER-1", "DAY", new BigDecimal("20"),
                new BigDecimal("19"), BigDecimal.ONE, "SHEETS", actorId);

        assertThrows(ConflictException.class,
                () -> production.reverseWipMovement(issue.getId(), "Attempt after consumption", actorId));
        assertEquals(new BigDecimal("80.000"), production.currentWip(job.getId()));
    }

    private UUID ensureUnit(String code, String name) {
        return jdbc.query("SELECT id FROM units_of_measure WHERE code = ?", (rs, row) -> rs.getObject(1, UUID.class), code)
                .stream().findFirst().orElseGet(() -> {
                    UUID id = UUID.randomUUID();
                    jdbc.update("""
                            INSERT INTO units_of_measure (id, code, name, decimal_places, active)
                            VALUES (?, ?, ?, 6, TRUE)
                            """, id, code, name);
                    fixtureUnitIds.add(id);
                    return id;
                });
    }

    private SalesOrderService.SalesOrderView createSalesOrderFixture(UUID actorId) {
        String token = UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase();
        UUID boxUnitId = ensureUnit("BOX", "Box");
        UUID rawUnitId = ensureUnit("KG", "Kilogram");
        UUID customerId = UUID.randomUUID();
        UUID specificationId = UUID.randomUUID();
        UUID specificationVersionId = UUID.randomUUID();
        UUID finishedGoodItemId = UUID.randomUUID();
        UUID rawMaterialItemId = UUID.randomUUID();
        fixtureItemIds.add(finishedGoodItemId);
        fixtureItemIds.add(rawMaterialItemId);

        jdbc.update("""
                INSERT INTO items (id, item_code, name, category, base_unit_id, active, item_type)
                VALUES (?, ?, 'Test finished box', 'Packaging', ?, TRUE, 'FINISHED_GOOD')
                """, finishedGoodItemId, "FG-" + token, boxUnitId);
        jdbc.update("""
                INSERT INTO items (id, item_code, name, category, base_unit_id, active, item_type)
                VALUES (?, ?, 'Test kraft paper', 'Paper', ?, TRUE, 'RAW_MATERIAL')
                """, rawMaterialItemId, "RM-" + token, rawUnitId);
        jdbc.update("""
                INSERT INTO sales_customers (id, name, category, active)
                VALUES (?, ?, 'PARAS', TRUE)
                """, customerId, "Test customer " + token);
        jdbc.update("""
                INSERT INTO sales_box_specifications
                    (id, specification_code, name, active, created_by, updated_by)
                VALUES (?, ?, 'Test specification', TRUE, ?, ?)
                """, specificationId, "SPEC-" + token, actorId, actorId);
        String attributes = "{\"size\":\"test\","
                + "\"finishedGoodItemId\":\"" + finishedGoodItemId + "\","
                + "\"finishedGoodItemCode\":\"FG-" + token + "\","
                + "\"billOfMaterials\":[{\"rawMaterialItemId\":\"" + rawMaterialItemId + "\","
                + "\"itemCode\":\"RM-" + token + "\",\"itemName\":\"Test kraft paper\","
                + "\"quantityPerFinishedBox\":1,\"unitCode\":\"KG\"}]}";
        jdbc.update("""
                INSERT INTO sales_box_specification_versions
                    (id, specification_id, version_number, attributes, change_reason, created_by)
                VALUES (?, ?, 1, ?::jsonb, 'Integration fixture', ?)
                """, specificationVersionId, specificationId, attributes, actorId);

        SalesOrderService.SalesOrderView created = salesOrders.createOrder(new SalesOrderService.CreateOrderCommand(
                "SO-" + token, customerId, CustomerCategory.PARAS, specificationVersionId,
                new BigDecimal("100"), boxUnitId, LocalDate.of(2027, 1, 10), null), actorId);
        return salesOrders.confirmOrder(created.id(), actorId);
    }

    private void issueBomMaterials(UUID jobCardId, UUID actorId) {
        List<Map<String, Object>> requirements = jdbc.queryForList("""
                SELECT (line ->> 'rawMaterialItemId')::uuid AS item_id,
                       ((line ->> 'quantityPerFinishedBox')::numeric * jc.planned_quantity) AS required_quantity,
                       line ->> 'unitCode' AS unit_code
                FROM production_job_cards jc
                JOIN sales_box_specification_versions sv ON sv.id = jc.sales_box_specification_version_id
                CROSS JOIN LATERAL jsonb_array_elements(
                    COALESCE(sv.attributes -> 'billOfMaterials', '[]'::jsonb)
                ) AS line
                WHERE jc.id = ?
                """, jobCardId);
        if (requirements.isEmpty()) throw new IllegalStateException("Integration fixture Job Card has no BOM.");
        for (Map<String, Object> requirement : requirements) {
            UUID itemId = (UUID) requirement.get("item_id");
            BigDecimal quantity = (BigDecimal) requirement.get("required_quantity");
            String unitCode = (String) requirement.get("unit_code");
            UUID unitId = jdbc.queryForObject("SELECT id FROM units_of_measure WHERE code = ?",
                    UUID.class, unitCode);
            UUID locationId = UUID.randomUUID();
            UUID inwardId = UUID.randomUUID();
            UUID receiptLineId = UUID.randomUUID();
            UUID reelId = UUID.randomUUID();
            fixtureLocationIds.add(locationId);
            String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 12);
            jdbc.update("""
                    INSERT INTO storage_locations (id, code, name, location_type, active)
                    VALUES (?, ?, 'Production integration stock', 'RAW_MATERIAL', TRUE)
                    """, locationId, "IT-" + suffix);
            jdbc.update("""
                    INSERT INTO warehouse_inwards
                        (id, goods_receipt_id, goods_receipt_line_id, item_id,
                         source_quantity, source_unit_id, checked_quantity, checked_unit_id,
                         location_id, status, recorded_by)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACCEPTED', ?)
                    """, inwardId, UUID.randomUUID(), receiptLineId, itemId,
                    quantity, unitId, quantity, unitId, locationId, actorId);
            jdbc.update("""
                    INSERT INTO warehouse_stock_reels (id, inward_id, item_id, reel_label, initial_quantity)
                    VALUES (?, ?, ?, ?, ?)
                    """, reelId, inwardId, itemId, "IT-REEL-" + suffix, quantity);
            jdbc.update("""
                    INSERT INTO warehouse_stock_movements
                        (id, item_id, reel_id, movement_type, quantity, destination_location_id,
                         idempotency_key, reason, actor_account_id)
                    VALUES (?, ?, ?, 'INWARD', ?, ?, ?, 'Integration test accepted inward', ?)
                    """, UUID.randomUUID(), itemId, reelId, quantity, locationId,
                    "it-inward-" + suffix, actorId);
            warehouse.issueMaterialToJobCard(new WarehouseService.MaterialIssueRequest(
                    jobCardId, reelId, locationId, quantity, "it-issue-" + suffix,
                    "Integration fixture BOM issue", null), actorId);
        }
    }

    @Test
    void jobCardsUseTheSalesOrderSpecificationSnapshotAndOneOrderCanHaveMultipleJobs() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-sales-link-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();
        SalesOrderService.SalesOrderView order = createSalesOrderFixture(actorId);

        var first = production.createJobCard("P-LINK-A-" + UUID.randomUUID().toString().substring(0, 8),
                order.id(), new BigDecimal("40"), actorId);
        var second = production.createJobCard("P-LINK-B-" + UUID.randomUUID().toString().substring(0, 8),
                order.id(), new BigDecimal("60"), actorId);

        assertEquals(order.id(), first.getSalesOrderId());
        assertEquals(order.id(), second.getSalesOrderId());
        assertEquals(order.boxSpecificationVersionId(), first.getSalesBoxSpecificationVersionId());
        assertEquals(order.boxSpecificationVersionId(), second.getSalesBoxSpecificationVersionId());
        assertEquals(order.salesOrderNumber(), first.getSalesOrderReference());
        assertTrue(first.getSpecificationSnapshot().contains("SPEC-"));
        assertEquals("BOX", jdbc.queryForObject("SELECT code FROM units_of_measure WHERE id = ?", String.class,
                order.quantityUnitId()));
        assertEquals("SHEETS", first.getQuantityUnit());
        assertThrows(ConflictException.class, () -> production.createJobCard(
                "P-LINK-OVER-" + UUID.randomUUID().toString().substring(0, 8),
                order.id(), BigDecimal.ONE, actorId));
    }



    @Test
    void salesAmendmentsFlagEveryLinkedJobAndProductionReviewDoesNotRewriteItsSnapshot() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-sales-review-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();
        SalesOrderService.SalesOrderView order = createSalesOrderFixture(actorId);

        var first = production.createJobCard("P-REVIEW-A-" + UUID.randomUUID().toString().substring(0, 8),
                order.id(), new BigDecimal("40"), actorId);
        var second = production.createJobCard("P-REVIEW-B-" + UUID.randomUUID().toString().substring(0, 8),
                order.id(), new BigDecimal("60"), actorId);
        String unitCode = jdbc.queryForObject("SELECT code FROM units_of_measure WHERE id = ?",
                String.class, order.quantityUnitId());
        String legacySnapshot = "{\"legacy\":true}";
        var legacy = jobs.saveAndFlush(new com.factoryerp.production.domain.ProductionJobCard(
                "P-LEGACY-" + UUID.randomUUID().toString().substring(0, 8),
                order.salesOrderNumber(), "LEGACY-SPEC", legacySnapshot, new BigDecimal("20"), unitCode));
        balances.saveAndFlush(new com.factoryerp.production.domain.CorrugatedWipBalance(legacy.getId(), unitCode));
        String originalSnapshot = first.getSpecificationSnapshot();
        UUID originalSpecificationVersion = first.getSalesBoxSpecificationVersionId();

        UUID kilogramUnitId = jdbc.queryForObject("SELECT id FROM units_of_measure WHERE code = 'KG'", UUID.class);
        assertThrows(ConflictException.class, () -> salesOrders.amendOrder(order.id(),
                new SalesOrderService.AmendOrderCommand(null, null, null, null,
                        null, kilogramUnitId, null, null,
                        "Attempt to change mapped order away from BOX", order.version()), actorId));
        assertThrows(ConflictException.class, () -> salesOrders.amendOrder(order.id(),
                new SalesOrderService.AmendOrderCommand(null, null, null, null,
                        new BigDecimal("119"), null, null, null,
                        "Attempt to reduce below planned production", order.version()), actorId));

        SalesOrderService.SalesOrderView amended = salesOrders.amendOrder(order.id(),
                new SalesOrderService.AmendOrderCommand(null, null, null, null,
                        new BigDecimal("120"), null, null, null,
                        "Increase order quantity", order.version()), actorId);
        SalesOrderService.SalesOrderView amendedAgain = salesOrders.amendOrder(order.id(),
                new SalesOrderService.AmendOrderCommand(null, null, null, null,
                        null, null, LocalDate.of(2027, 1, 20), null,
                        "Move requested due date", amended.version()), actorId);

        var firstFlagged = jobs.findById(first.getId()).orElseThrow();
        var secondFlagged = jobs.findById(second.getId()).orElseThrow();
        var legacyFlagged = jobs.findById(legacy.getId()).orElseThrow();
        assertTrue(firstFlagged.isSalesOrderReviewRequired());
        assertTrue(secondFlagged.isSalesOrderReviewRequired());
        assertTrue(legacyFlagged.isSalesOrderReviewRequired());
        assertNull(legacyFlagged.getSalesOrderId());
        assertEquals(legacySnapshot, legacyFlagged.getSpecificationSnapshot());
        assertEquals(amendedAgain.revisionNumber(), firstFlagged.getSalesOrderRevisionPending());
        assertEquals(order.revisionNumber(), firstFlagged.getSalesOrderRevisionAtCreation());
        assertEquals(originalSpecificationVersion, firstFlagged.getSalesBoxSpecificationVersionId());
        assertEquals(originalSnapshot, firstFlagged.getSpecificationSnapshot());

        String reviewNote = "Reviewed; existing production run retains its original basis";
        production.acknowledgeSalesOrderAmendment(first.getId(), reviewNote, actorId);
        var reviewed = jobs.findById(first.getId()).orElseThrow();
        assertFalse(reviewed.isSalesOrderReviewRequired());
        assertNull(reviewed.getSalesOrderRevisionPending());
        assertEquals(amendedAgain.revisionNumber(), reviewed.getSalesOrderReviewedRevision());
        assertEquals(reviewNote, reviewed.getSalesOrderReviewNote());
        assertEquals(originalSpecificationVersion, reviewed.getSalesBoxSpecificationVersionId());
        assertEquals(originalSnapshot, reviewed.getSpecificationSnapshot());
    }

    @Test
    void productionJobCardManagersCanSelectSalesOrdersThroughTheReadOnlyContract() throws Exception {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        String password = "Production-Sales-Select-25!";
        String username = "production-sales-select-" + UUID.randomUUID();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole, username,
                passwordEncoder.encode(password))).getId();
        SalesOrderService.SalesOrderView order = createSalesOrderFixture(actorId);

        MvcResult login = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn();
        MockHttpSession session = (MockHttpSession) login.getRequest().getSession(false);

        mockMvc.perform(get("/api/production/sales-orders").session(session))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString(order.salesOrderNumber())))
                .andExpect(content().string(containsString("SPEC-")));
    }

    @Test
    void jobCardCreationRejectsAnUnknownSalesOrder() {
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UUID actorId = accounts.saveAndFlush(new UserAccount(null, adminRole,
                "production-sales-missing-" + UUID.randomUUID(), passwordEncoder.encode("Test-Password-25!"))).getId();

        assertThrows(com.factoryerp.common.NotFoundException.class,
                () -> production.createJobCard("P-MISSING-" + UUID.randomUUID().toString().substring(0, 8),
                        UUID.randomUUID(), new BigDecimal("10"), actorId));
    }

}
