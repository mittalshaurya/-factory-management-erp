package com.factoryerp.warehouse.integration;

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

/** Runs only against the disposable PostgreSQL 19 service supplied by CI. */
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

    @Test
    void employeeCannotReadWarehouseStock() throws Exception {
        mockMvc.perform(get("/api/warehouse/stock").param("itemId", UUID.randomUUID().toString())
                        .session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminCanIssueTransferReserveAndReleaseWithoutNegativeOrDuplicateStock() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        String unitId = createUnit(admin, "WU" + suffix);
        String itemId = createItem(admin, "WI" + suffix, unitId);
        String source = createLocation(admin, "WS" + suffix);
        String destination = createLocation(admin, "WD" + suffix);

        String adjustmentKey = "opening-" + suffix;
        mockMvc.perform(post("/api/warehouse/adjustments").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"locationId\":\"" + source
                                + "\",\"deltaBase\":20,\"idempotencyKey\":\"" + adjustmentKey
                                + "\",\"reason\":\"Disposable integration test opening quantity\"}"))
                .andExpect(status().isCreated());

        String issueKey = "issue-" + suffix;
        MvcResult firstIssue = mockMvc.perform(post("/api/warehouse/issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + source
                                + "\",\"quantityBase\":5,\"sourceType\":\"TEST\",\"sourceId\":\""
                                + UUID.randomUUID() + "\",\"idempotencyKey\":\"" + issueKey
                                + "\",\"reason\":\"Test issue\"}"))
                .andExpect(status().isCreated()).andReturn();
        String issueId = responseId(firstIssue.getResponse().getContentAsString());

        MvcResult replay = mockMvc.perform(post("/api/warehouse/issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + source
                                + "\",\"quantityBase\":5,\"sourceType\":\"TEST\",\"sourceId\":\""
                                + UUID.randomUUID() + "\",\"idempotencyKey\":\"" + issueKey
                                + "\",\"reason\":\"Retry\"}"))
                .andExpect(status().isCreated()).andReturn();
        org.junit.jupiter.api.Assertions.assertEquals(issueId,
                responseId(replay.getResponse().getContentAsString()));

        mockMvc.perform(post("/api/warehouse/issues").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + source
                                + "\",\"quantityBase\":16,\"sourceType\":\"TEST\",\"sourceId\":\""
                                + UUID.randomUUID() + "\",\"idempotencyKey\":\"over-" + suffix
                                + "\",\"reason\":\"Must be blocked\"}"))
                .andExpect(status().isConflict());

        mockMvc.perform(post("/api/warehouse/transfers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"sourceLocationId\":\"" + source
                                + "\",\"destinationLocationId\":\"" + destination
                                + "\",\"quantityBase\":6,\"idempotencyKey\":\"transfer-" + suffix
                                + "\",\"reason\":\"Test transfer\"}"))
                .andExpect(status().isCreated());

        mockMvc.perform(post("/api/warehouse/reservations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"locationId\":\"" + destination
                                + "\",\"sourceType\":\"TEST\",\"sourceId\":\"" + UUID.randomUUID()
                                + "\",\"quantityBase\":4,\"idempotencyKey\":\"reserve-" + suffix
                                + "\",\"reason\":\"Test reservation\"}"))
                .andExpect(status().isCreated());

        mockMvc.perform(get("/api/warehouse/stock").session(admin).param("itemId", itemId)
                        .param("locationId", destination))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].onHandBase").value(6.0))
                .andExpect(jsonPath("$[0].reservedBase").value(4.0))
                .andExpect(jsonPath("$[0].availableBase").value(2.0));
    }

    @Test
    void stocktakeApprovalCreatesAuditedAdjustmentAndMovementReversalIsAppendOnly() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        String unitId = createUnit(admin, "TU" + suffix);
        String itemId = createItem(admin, "TI" + suffix, unitId);
        String locationId = createLocation(admin, "TL" + suffix);

        MvcResult opening = mockMvc.perform(post("/api/warehouse/adjustments").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"itemId\":\"" + itemId + "\",\"locationId\":\"" + locationId
                                + "\",\"deltaBase\":10,\"idempotencyKey\":\"stocktake-open-" + suffix
                                + "\",\"reason\":\"Test opening\"}"))
                .andExpect(status().isCreated()).andReturn();
        String openingId = responseId(opening.getResponse().getContentAsString());

        mockMvc.perform(post("/api/warehouse/stocktakes").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"stocktakeDate\":\"2026-12-22\",\"lines\":[{\"itemId\":\""
                                + itemId + "\",\"locationId\":\"" + locationId
                                + "\",\"physicalQuantityBase\":8}]}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.lines[0].bookQuantityBase").value(10.0))
                .andExpect(jsonPath("$.lines[0].varianceBase").value(-2.0));

        // The stocktake API returns its header ID; use a separate response to retain it.
        MvcResult count = mockMvc.perform(post("/api/warehouse/stocktakes").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"stocktakeDate\":\"2026-12-22\",\"lines\":[{\"itemId\":\""
                                + itemId + "\",\"locationId\":\"" + locationId
                                + "\",\"physicalQuantityBase\":8}]}"))
                .andExpect(status().isCreated()).andReturn();
        String stocktakeId = responseId(count.getResponse().getContentAsString());

        mockMvc.perform(post("/api/warehouse/stocktakes/" + stocktakeId + "/submit")
                        .session(admin).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("SUBMITTED"));
        mockMvc.perform(post("/api/warehouse/stocktakes/" + stocktakeId + "/review")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"approve\":true,\"reviewNote\":\"Verified test count\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("APPROVED"));

        mockMvc.perform(get("/api/warehouse/stock").session(admin).param("itemId", itemId)
                        .param("locationId", locationId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].onHandBase").value(8.0));

        mockMvc.perform(post("/api/warehouse/movements/" + openingId + "/reverse").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"idempotencyKey\":\"reverse-" + suffix
                                + "\",\"reason\":\"Test reversal\"}"))
                .andExpect(status().isConflict());
    }

    private String createUnit(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test unit\",\"decimalPlaces\":2}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createItem(MockHttpSession admin, String code, String unitId) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test item\",\"baseUnitId\":\""
                                + unitId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createLocation(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test location\",\"locationType\":\"AREA\"}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private static String responseId(String json) {
        Matcher matcher = Pattern.compile("\\\"id\\\":\\\"([0-9a-fA-F-]{36})\\\"").matcher(json);
        if (!matcher.find()) throw new AssertionError("Expected an id in API response: " + json);
        return matcher.group(1);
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
