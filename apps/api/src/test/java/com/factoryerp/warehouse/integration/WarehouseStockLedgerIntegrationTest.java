package com.factoryerp.warehouse.integration;

import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class WarehouseStockLedgerIntegrationTest {
    private static final String PASSWORD = "Warehouse-Integration-Password-25!";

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

    @Autowired private MockMvc mockMvc;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private RoleRepository roles;
    @Autowired private UserAccountRepository accounts;
    @Autowired private EmployeeRepository employees;
    @Autowired private JdbcTemplate jdbc;

    @Test
    void employeeCannotReadWarehouseRecords() throws Exception {
        mockMvc.perform(get("/api/warehouse/inwards").session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminCanRecordPhysicalInwardButItRemainsUnavailableUntilQualityDecision() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "WHU" + suffix);
        String itemId = createItem(admin, "WHI" + suffix, unitId);
        String locationId = createLocation(admin, "WHL" + suffix);

        ReceiptRefs receipt = createGoodsReceipt(admin, suffix, itemId, unitId, "100");
        String receiptId = receipt.receiptId();
        String receiptLineId = receipt.lineId();
        MvcResult result = mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"goodsReceiptId\":\"" + receiptId + "\","
                                + "\"goodsReceiptLineId\":\"" + receiptLineId + "\","
                                + "\"itemId\":\"" + itemId + "\","
                                + "\"sourceQuantity\":100,\"sourceUnitId\":\"" + unitId + "\","
                                + "\"checkedQuantity\":98,\"checkedUnitId\":\"" + unitId + "\","
                                + "\"locationId\":\"" + locationId + "\","
                                + "\"discrepancyNote\":\"Two units short\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("AWAITING_QUALITY"))
                .andExpect(jsonPath("$.checkedQuantity").value(98))
                .andReturn();

        String inwardId = responseId(result.getResponse().getContentAsString());
        mockMvc.perform(get("/api/warehouse/inwards").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.id == '" + inwardId + "')]").exists());

        MockHttpSession qualityInspector = session("QUALITY_INSPECTOR");
        mockMvc.perform(get("/api/warehouse/inwards/pending-quality").session(qualityInspector))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.id == '" + inwardId + "')]").exists());
        mockMvc.perform(get("/api/warehouse/inwards").session(qualityInspector))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(0))
                .andExpect(jsonPath("$.available").value(0));
    }

    @Test
    void qualityAcceptancePostsOnlyTheAcceptedQuantityAndCannotBeRepeated() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "QAI" + suffix);
        String itemId = createItem(admin, "QAI" + suffix, unitId);
        String locationId = createLocation(admin, "QAL" + suffix);
        ReceiptRefs receipt = createGoodsReceipt(admin, suffix, itemId, unitId, "100");

        MvcResult inwardResult = mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"goodsReceiptId\":\"" + receipt.receiptId() + "\","
                                + "\"goodsReceiptLineId\":\"" + receipt.lineId() + "\","
                                + "\"itemId\":\"" + itemId + "\","
                                + "\"sourceQuantity\":100,\"sourceUnitId\":\"" + unitId + "\","
                                + "\"checkedQuantity\":98,\"checkedUnitId\":\"" + unitId + "\","
                                + "\"locationId\":\"" + locationId + "\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("AWAITING_QUALITY"))
                .andReturn();
        String inwardId = responseId(inwardResult.getResponse().getContentAsString());

        MockHttpSession inspector = session("QUALITY_INSPECTOR");
        String decision = "{\"warehouseInwardId\":\"" + inwardId + "\","
                + "\"disposition\":\"ACCEPT\",\"acceptedQuantity\":75,"
                + "\"inspectionNotes\":\"Accepted 75 units after inspection\"}";
        mockMvc.perform(post("/api/quality/inward-inspections").session(inspector).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(decision))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.warehouseInwardId").value(inwardId))
                .andExpect(jsonPath("$.disposition").value("ACCEPT"))
                .andExpect(jsonPath("$.acceptedQuantity").value(75))
                .andExpect(jsonPath("$.checkedUnitCode").value(("QAI" + suffix).toUpperCase()));

        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(75))
                .andExpect(jsonPath("$.available").value(75));
        mockMvc.perform(get("/api/warehouse/inwards").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.id == '" + inwardId + "')].status")
                        .value(org.hamcrest.Matchers.contains("ACCEPTED")));

        mockMvc.perform(post("/api/quality/inward-inspections").session(inspector).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(decision))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/warehouse/inwards").session(inspector).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                         .content("{\"goodsReceiptId\":\"" + receipt.receiptId() + "\",\"goodsReceiptLineId\":\"" + receipt.lineId() + "\",\"itemId\":\"" + itemId + "\",\"sourceQuantity\":100,\"sourceUnitId\":\"" + unitId + "\",\"checkedQuantity\":98,\"checkedUnitId\":\"" + unitId + "\",\"locationId\":\"" + locationId + "\"}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void heldAndRejectedInwardsNeverCreateAvailableStock() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "QHR" + suffix);
        String itemId = createItem(admin, "QHR" + suffix, unitId);
        String locationId = createLocation(admin, "QHRL" + suffix);
        MockHttpSession inspector = session("QUALITY_INSPECTOR");

        for (String disposition : new String[]{"HOLD", "REJECT"}) {
            String lineSuffix = suffix + disposition.substring(0, 1);
            ReceiptRefs receipt = createGoodsReceipt(admin, lineSuffix, itemId, unitId, "10");
            MvcResult inwardResult = mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"goodsReceiptId\":\"" + receipt.receiptId() + "\","
                                    + "\"goodsReceiptLineId\":\"" + receipt.lineId() + "\","
                                    + "\"itemId\":\"" + itemId + "\","
                                    + "\"sourceQuantity\":10,\"sourceUnitId\":\"" + unitId + "\","
                                    + "\"checkedQuantity\":10,\"checkedUnitId\":\"" + unitId + "\","
                                    + "\"locationId\":\"" + locationId + "\"}"))
                    .andExpect(status().isCreated()).andReturn();
            String inwardId = responseId(inwardResult.getResponse().getContentAsString());

            mockMvc.perform(post("/api/quality/inward-inspections").session(inspector).with(csrf())
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"warehouseInwardId\":\"" + inwardId + "\","
                                    + "\"disposition\":\"" + disposition + "\","
                                    + "\"acceptedQuantity\":0,\"inspectionNotes\":\"Disposition recorded\"}"))
                    .andExpect(status().isCreated())
                    .andExpect(jsonPath("$.disposition").value(disposition));
        }

        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(0))
                .andExpect(jsonPath("$.available").value(0));
    }

    @Test
    void approvedStocktakePostsAnAuditedAdjustmentAndChangesDerivedBalance() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "WHT" + suffix);
        String itemId = createItem(admin, "WHTI" + suffix, unitId);
        String locationId = createLocation(admin, "WHTL" + suffix);

        MvcResult created = mockMvc.perform(post("/api/warehouse/stocktakes").session(admin).with(csrf()))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("DRAFT"))
                .andReturn();
        String stocktakeId = responseId(created.getResponse().getContentAsString());

        mockMvc.perform(post("/api/warehouse/stocktakes/" + stocktakeId + "/lines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"locationId\":\"" + locationId
                                + "\",\"physicalQuantity\":50}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.lines[0].bookQuantity").value(0))
                .andExpect(jsonPath("$.lines[0].variance").value(50));

        mockMvc.perform(post("/api/warehouse/stocktakes/" + stocktakeId + "/submit").session(admin).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("SUBMITTED"));

        mockMvc.perform(post("/api/warehouse/stocktakes/" + stocktakeId + "/approve").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"reason\":\"Opening physical stocktake\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("APPROVED"));

        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(50))
                .andExpect(jsonPath("$.available").value(50));

        mockMvc.perform(get("/api/warehouse/stocktakes").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].status").value("APPROVED"));

        mockMvc.perform(get("/api/warehouse/movements").session(admin).param("itemId", itemId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].movementType").value("ADJUSTMENT"))
                .andExpect(jsonPath("$[0].quantity").value(50));

        String destinationId = createLocation(admin, "WHD" + suffix);
        mockMvc.perform(post("/api/warehouse/transfers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + locationId
                                + "\",\"destinationLocationId\":\"" + destinationId
                                + "\",\"quantity\":15,\"idempotencyKey\":\"transfer-" + suffix
                                + "\",\"reason\":\"Move stock to secondary area\"}"))
                .andExpect(status().isCreated());

        mockMvc.perform(post("/api/warehouse/transfers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + locationId
                                + "\",\"destinationLocationId\":\"" + destinationId
                                + "\",\"quantity\":15,\"idempotencyKey\":\"transfer-" + suffix
                                + "\",\"reason\":\"Move to secondary area\"}"))
                .andExpect(status().isConflict());

        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(35))
                .andExpect(jsonPath("$.available").value(35));
        mockMvc.perform(get("/api/warehouse/stock").session(admin)
                        .param("itemId", itemId).param("locationId", destinationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(15))
                .andExpect(jsonPath("$.available").value(15));

        mockMvc.perform(post("/api/warehouse/transfers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + locationId
                                + "\",\"destinationLocationId\":\"" + destinationId
                                + "\",\"quantity\":40,\"idempotencyKey\":\"transfer-over-" + suffix
                                + "\",\"reason\":\"Attempt excessive transfer\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void sameGoodsReceiptLineCannotBeInwardedTwice() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "WHU" + suffix);
        String itemId = createItem(admin, "WHI" + suffix, unitId);
        String locationId = createLocation(admin, "WHL" + suffix);
        ReceiptRefs receipt = createGoodsReceipt(admin, suffix, itemId, unitId, "10");
        String receiptId = receipt.receiptId();
        String receiptLineId = receipt.lineId();
        String body = "{\"goodsReceiptId\":\"" + receiptId + "\","
                + "\"goodsReceiptLineId\":\"" + receiptLineId + "\","
                + "\"itemId\":\"" + itemId + "\","
                + "\"sourceQuantity\":10,\"sourceUnitId\":\"" + unitId + "\","
                + "\"checkedQuantity\":10,\"checkedUnitId\":\"" + unitId + "\","
                + "\"locationId\":\"" + locationId + "\"}";
        String otherItemId = createItem(admin, "WHX" + suffix, unitId);
        mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body.replace(itemId, otherItemId)))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body.replace("\"sourceQuantity\":10", "\"sourceQuantity\":9")))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body.replace(receiptId, UUID.randomUUID().toString())))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict());
    }


    @Test
    void acceptedReelsCanBePartiallyIssuedToAJobCardAndReversed() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "RMI" + suffix);
        String itemId = createItem(admin, "RMI" + suffix, unitId);
        String locationId = createLocation(admin, "RMIL" + suffix);
        ReceiptRefs receipt = createGoodsReceipt(admin, suffix, itemId, unitId, "100");

        MvcResult inwardResult = mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"goodsReceiptId\":\"" + receipt.receiptId() + "\","
                                + "\"goodsReceiptLineId\":\"" + receipt.lineId() + "\","
                                + "\"itemId\":\"" + itemId + "\","
                                + "\"sourceQuantity\":100,\"sourceUnitId\":\"" + unitId + "\","
                                + "\"checkedQuantity\":100,\"checkedUnitId\":\"" + unitId + "\","
                                + "\"locationId\":\"" + locationId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        String inwardId = responseId(inwardResult.getResponse().getContentAsString());

        MvcResult reelsResult = mockMvc.perform(post("/api/warehouse/inwards/" + inwardId + "/reels")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"reels\":[{\"reelLabel\":\"REEL-A-" + suffix + "\",\"quantity\":60},"
                                + "{\"reelLabel\":\"REEL-B-" + suffix + "\",\"quantity\":40}]}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.length()").value(2)).andReturn();
        String reelId = responseId(reelsResult.getResponse().getContentAsString());

        MockHttpSession inspector = session("QUALITY_INSPECTOR");
        mockMvc.perform(post("/api/quality/inward-inspections").session(inspector).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"warehouseInwardId\":\"" + inwardId + "\","
                                + "\"disposition\":\"ACCEPT\",\"acceptedQuantity\":100,"
                                + "\"inspectionNotes\":\"All registered reels accepted\"}"))
                .andExpect(status().isCreated());

        mockMvc.perform(get("/api/warehouse/reels/available").session(admin).param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].reelId").value(reelId));

        String jobCardId = createProductionJobCard(admin, suffix, unitId, itemId);

        mockMvc.perform(get("/api/warehouse/material-issues/job-cards").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].jobCardNumber").value("JC-" + suffix));

        String issueBody = "{\"jobCardId\":\"" + jobCardId + "\","
                + "\"reelId\":\"" + reelId + "\",\"locationId\":\"" + locationId + "\","
                + "\"quantity\":25,\"idempotencyKey\":\"material-issue-" + suffix + "\","
                + "\"reason\":\"Issue reel portion to Job Card\"}";
        MvcResult issueResult = mockMvc.perform(post("/api/warehouse/material-issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(issueBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.movementType").value("ISSUE"))
                .andExpect(jsonPath("$.sourceSystem").value("PRODUCTION_JOB_CARD"))
                .andReturn();
        String issueId = responseId(issueResult.getResponse().getContentAsString());

        mockMvc.perform(post("/api/warehouse/material-issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(issueBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(issueId));

        mockMvc.perform(get("/api/warehouse/reels/" + reelId + "/balance").session(admin)
                        .param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(35))
                .andExpect(jsonPath("$.available").value(35));

        mockMvc.perform(get("/api/warehouse/material-issues").session(admin).param("jobCardId", jobCardId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(issueId));

        mockMvc.perform(post("/api/warehouse/material-issues/" + issueId + "/reverse").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"reason\":\"Return unused reel quantity\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.movementType").value("REVERSAL"));

        mockMvc.perform(get("/api/warehouse/reels/" + reelId + "/balance").session(admin)
                        .param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(60))
                .andExpect(jsonPath("$.available").value(60));
    }

    @Test
    void assignedMaintenanceTechnicianIssuesSparePartThroughWarehouseLedgerAndAdminCanReverseIt() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "MSP" + suffix);
        String itemId = createItem(admin, "MSP" + suffix, unitId, "SPARE_PART");
        String locationId = createLocation(admin, "MSPL" + suffix);
        ReceiptRefs receipt = createGoodsReceipt(admin, suffix, itemId, unitId, "100");

        MvcResult inwardResult = mockMvc.perform(post("/api/warehouse/inwards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"goodsReceiptId\":\"" + receipt.receiptId() + "\","
                                + "\"goodsReceiptLineId\":\"" + receipt.lineId() + "\","
                                + "\"itemId\":\"" + itemId + "\","
                                + "\"sourceQuantity\":100,\"sourceUnitId\":\"" + unitId + "\","
                                + "\"checkedQuantity\":100,\"checkedUnitId\":\"" + unitId + "\","
                                + "\"locationId\":\"" + locationId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        String inwardId = responseId(inwardResult.getResponse().getContentAsString());

        MvcResult reelsResult = mockMvc.perform(post("/api/warehouse/inwards/" + inwardId + "/reels")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"reels\":[{\"reelLabel\":\"MAINT-REEL-" + suffix + "\",\"quantity\":100}]}"))
                .andExpect(status().isCreated()).andReturn();
        String reelId = responseId(reelsResult.getResponse().getContentAsString());

        mockMvc.perform(post("/api/quality/inward-inspections").session(session("QUALITY_INSPECTOR")).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"warehouseInwardId\":\"" + inwardId + "\","
                                + "\"disposition\":\"ACCEPT\",\"acceptedQuantity\":100,"
                                + "\"inspectionNotes\":\"Spare part stock accepted\"}"))
                .andExpect(status().isCreated());

        String productionJobCardId = createProductionJobCard(admin, suffix + "-PROD", unitId);
        mockMvc.perform(post("/api/warehouse/material-issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"jobCardId\":\"" + productionJobCardId + "\","
                                + "\"reelId\":\"" + reelId + "\",\"locationId\":\"" + locationId + "\","
                                + "\"quantity\":1,\"idempotencyKey\":\"spare-part-production-" + suffix + "\","
                                + "\"reason\":\"Verify spare part cannot be issued to Production\"}"))
                .andExpect(status().isConflict());

        MvcResult employeeResult = mockMvc.perform(post("/api/employees").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"fullName\":\"Maintenance Technician " + suffix + "\","
                                + "\"designation\":\"Technician\",\"departmentCode\":\"MAINTENANCE\","
                                + "\"joiningDate\":\"2026-12-25\"}"))
                .andExpect(status().isOk()).andReturn();
        String employeeId = responseId(employeeResult.getResponse().getContentAsString());
        Employee employee = employees.findById(UUID.fromString(employeeId)).orElseThrow();
        Role technicianRole = roles.findByCode("MAINTENANCE_TECHNICIAN").orElseThrow();
        String username = "maintenance-" + suffix.toLowerCase(java.util.Locale.ROOT);
        UserAccount technicianAccount = new UserAccount(employee, technicianRole, username,
                passwordEncoder.encode(PASSWORD));
        technicianAccount.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(technicianAccount);
        MockHttpSession technician = login(username);

        MvcResult breakdownResult = mockMvc.perform(post("/api/maintenance/breakdowns").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"machineReference\":\"CORRUGATOR-" + suffix + "\","
                                + "\"problemDescription\":\"Drive bearing replacement\"}"))
                .andExpect(status().isOk()).andReturn();
        String breakdownId = responseId(breakdownResult.getResponse().getContentAsString());

        mockMvc.perform(post("/api/maintenance/breakdowns/" + breakdownId + "/assignment").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"technicianEmployeeId\":\"" + employeeId + "\"}"))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/maintenance/breakdowns/" + breakdownId + "/repair-start")
                        .session(technician).with(csrf()))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("IN_PROGRESS"));

        String issueBody = "{\"reelId\":\"" + reelId + "\",\"locationId\":\"" + locationId + "\","
                + "\"quantity\":25,\"idempotencyKey\":\"maintenance-spare-" + suffix + "\","
                + "\"reason\":\"Replace drive bearing\"}";
        MvcResult issueResult = mockMvc.perform(post("/api/maintenance/breakdowns/" + breakdownId + "/spare-parts")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON).content(issueBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.movementType").value("ISSUE"))
                .andExpect(jsonPath("$.sourceSystem").value("MAINTENANCE_BREAKDOWN"))
                .andExpect(jsonPath("$.sourceRecordId").value(breakdownId))
                .andReturn();
        String movementId = responseMovementId(issueResult.getResponse().getContentAsString());

        mockMvc.perform(post("/api/maintenance/breakdowns/" + breakdownId + "/spare-parts")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON).content(issueBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.movementId").value(movementId));

        mockMvc.perform(get("/api/maintenance/breakdowns/" + breakdownId + "/spare-parts").session(technician))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].movementType").value("ISSUE"));
        mockMvc.perform(get("/api/warehouse/reels/" + reelId + "/balance").session(admin)
                        .param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(75))
                .andExpect(jsonPath("$.available").value(75));

        mockMvc.perform(post("/api/warehouse/maintenance-spare-parts/" + breakdownId + "/" + movementId + "/reverse")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"reason\":\"Unused bearing returned to reel\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.movementType").value("REVERSAL"));
        mockMvc.perform(get("/api/warehouse/reels/" + reelId + "/balance").session(admin)
                        .param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.onHand").value(100))
                .andExpect(jsonPath("$.available").value(100));
    }

    @Test
    void maintenanceTechnicianCanReadSparePartAvailabilityWithoutWarehouseReadPermission() throws Exception {
        MockHttpSession technician = session("MAINTENANCE_TECHNICIAN");

        mockMvc.perform(get("/api/maintenance/breakdowns/spare-parts/available").session(technician))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/warehouse/inwards").session(technician))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/warehouse/inwards/pending-quality").session(technician))
                .andExpect(status().isForbidden());
    }

    private ReceiptRefs createGoodsReceipt(MockHttpSession admin, String suffix,
                                                String itemId, String unitId, String quantity) throws Exception {
        MvcResult supplier = mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"SUP" + suffix + "\",\"name\":\"Warehouse test supplier\",\"active\":true}"))
                .andExpect(status().isCreated()).andReturn();
        String supplierId = responseId(supplier.getResponse().getContentAsString());

        MvcResult order = mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"supplierId\":\"" + supplierId + "\",\"orderDate\":\"2026-12-24\","
                                + "\"lines\":[{\"category\":\"STANDARD_GOODS\",\"itemId\":\"" + itemId
                                + "\",\"description\":\"Warehouse test item\",\"unitId\":\"" + unitId
                                + "\",\"orderedQuantity\":" + quantity + "}]}"))
                .andExpect(status().isCreated()).andReturn();
        Matcher orderIds = Pattern.compile("\"id\":\"([0-9a-fA-F-]{36})\"")
                .matcher(order.getResponse().getContentAsString());
        if (!orderIds.find()) throw new AssertionError("Expected Purchase order id in response.");
        String orderId = orderIds.group(1);
        if (!orderIds.find()) throw new AssertionError("Expected Purchase order line id in response.");
        String orderLineId = orderIds.group(1);

        MvcResult goodsReceipt = mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"purchaseOrderId\":\"" + orderId + "\",\"receiptDate\":\"2026-12-24\","
                                + "\"lines\":[{\"purchaseOrderLineId\":\"" + orderLineId
                                + "\",\"receivedQuantity\":" + quantity + "}]}"))
                .andExpect(status().isCreated()).andReturn();
        Matcher receiptIds = Pattern.compile("\"id\":\"([0-9a-fA-F-]{36})\"")
                .matcher(goodsReceipt.getResponse().getContentAsString());
        if (!receiptIds.find()) throw new AssertionError("Expected Goods Receipt id in response.");
        String receiptId = receiptIds.group(1);
        if (!receiptIds.find()) throw new AssertionError("Expected Goods Receipt line id in response.");
        return new ReceiptRefs(receiptId, receiptIds.group(1));
    }

    private record ReceiptRefs(String receiptId, String lineId) {}

    private String createUnit(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Warehouse unit\",\"decimalPlaces\":2}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createItem(MockHttpSession admin, String code, String unitId) throws Exception {
        return createItem(admin, code, unitId, "RAW_MATERIAL");
    }

    private String createItem(MockHttpSession admin, String code, String unitId, String itemType) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Warehouse item\","
                                + "\"itemType\":\"" + itemType + "\",\"baseUnitId\":\"" + unitId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createProductionJobCard(MockHttpSession admin, String suffix, String rawUnitId) throws Exception {
        String rawMaterialItemId = createItem(admin, "BOM-RM-" + suffix, rawUnitId, "RAW_MATERIAL");
        return createProductionJobCard(admin, suffix, rawUnitId, rawMaterialItemId);
    }

    private String createProductionJobCard(MockHttpSession admin, String suffix, String rawUnitId,
                                            String rawMaterialItemId) throws Exception {
        String boxUnitId = jdbc.queryForList(
                "SELECT id::text FROM units_of_measure WHERE code = 'BOX'", String.class)
                .stream().findFirst().orElseGet(() -> {
                    try {
                        return createUnit(admin, "BOX");
                    } catch (Exception error) {
                        throw new IllegalStateException("Could not create the BOX unit for the production fixture.", error);
                    }
                });
        String finishedGoodItemId = createItem(admin, "FG-" + suffix, boxUnitId, "FINISHED_GOOD");
        String rawUnitCode = jdbc.queryForObject(
                "SELECT code FROM units_of_measure WHERE id = ?", String.class, UUID.fromString(rawUnitId));
        String rawItemCode = jdbc.queryForObject(
                "SELECT item_code FROM items WHERE id = ?", String.class, UUID.fromString(rawMaterialItemId));
        String rawItemName = jdbc.queryForObject(
                "SELECT name FROM items WHERE id = ?", String.class, UUID.fromString(rawMaterialItemId));

        MvcResult customer = mockMvc.perform(post("/api/sales/customers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Material issue customer " + suffix + "\",\"category\":\"PARAS\"}"))
                .andExpect(status().isOk()).andReturn();
        String customerId = responseId(customer.getResponse().getContentAsString());

        MvcResult specification = mockMvc.perform(post("/api/sales/box-specifications").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"specificationCode":"SPEC-%s","name":"Material issue specification %s",
                                 "attributes":{},"changeReason":"Integration test fixture"}
                                """.formatted(suffix, suffix)))
                .andExpect(status().isOk()).andReturn();
        String specificationId = responseId(specification.getResponse().getContentAsString());
        MvcResult mapping = mockMvc.perform(post("/api/sales/box-specifications/" + specificationId + "/production-mapping")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"finishedGoodItemId":"%s","billOfMaterials":[
                                  {"rawMaterialItemId":"%s","quantityPerFinishedBox":1,"unitCode":"%s"}],
                                 "changeReason":"Integration test fixture"}
                                """.formatted(finishedGoodItemId, rawMaterialItemId, rawUnitCode)))
                .andExpect(status().isOk()).andReturn();
        String specificationVersionId = stringValue(mapping.getResponse().getContentAsString(), "versionId");
        MvcResult order = mockMvc.perform(post("/api/sales/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"salesOrderNumber\":\"SO-" + suffix + "\","
                                + "\"customerId\":\"" + customerId + "\",\"salesGroup\":\"PARAS\","
                                + "\"boxSpecificationVersionId\":\"" + specificationVersionId + "\","
                                + "\"quantity\":100,\"quantityUnitId\":\"" + boxUnitId + "\","
                                + "\"dueDate\":\"2027-01-10\"}"))
                .andExpect(status().isOk()).andReturn();
        String salesOrderId = responseId(order.getResponse().getContentAsString());
        mockMvc.perform(post("/api/sales/orders/{id}/confirm", salesOrderId).session(admin).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        MvcResult job = mockMvc.perform(post("/api/production/job-cards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"jobCardNumber\":\"JC-" + suffix + "\","
                                + "\"salesOrderId\":\"" + salesOrderId + "\",\"plannedQuantity\":100}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(job.getResponse().getContentAsString());
    }

    private static String stringValue(String json, String field) {
        java.util.regex.Matcher matcher = Pattern.compile("\"" + Pattern.quote(field) + "\"\\s*:\\s*\"([^\"]+)\"")
                .matcher(json);
        if (!matcher.find()) throw new IllegalStateException("Missing JSON string field: " + field);
        return matcher.group(1);
    }

    private String createLocation(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Warehouse location\",\"locationType\":\"AREA\"}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private static String responseMovementId(String json) {
        Matcher matcher = Pattern.compile("\"movementId\":\"([0-9a-fA-F-]{36})\"").matcher(json);
        if (!matcher.find()) throw new AssertionError("Expected movementId in response: " + json);
        return matcher.group(1);
    }

    private static String responseId(String json) {
        Matcher matcher = Pattern.compile("\"id\":\"([0-9a-fA-F-]{36})\"").matcher(json);
        if (!matcher.find()) throw new AssertionError("Expected id in response: " + json);
        return matcher.group(1);
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "wh-" + roleCode.toLowerCase() + "-"
                + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
        Role role = roles.findByCode(roleCode).orElseThrow();
        UserAccount account = new UserAccount(null, role, username, passwordEncoder.encode(PASSWORD));
        account.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(account);
        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
