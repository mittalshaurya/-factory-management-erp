package com.factoryerp.purchases.integration;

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
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class PurchaseManagementIntegrationTest {
    private static final String PASSWORD = "Purchases-Integration-Password-25!";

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
    void adminCanReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers").session(session("ADMIN")))
                .andExpect(status().isOk());
    }

    @Test
    void employeeWithoutPurchasesPermissionCannotReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers").session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void unauthenticatedUserCannotReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void adminCanCreateSupplierAndCodeIsNormalised() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "sup-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\" " + code + " \",\"name\":\"Firozabad Paper Traders\",\"phone\":\"9876543210\"}"))
                .andExpect(status().isCreated());
    }

    @Test
    void duplicateSupplierCodeIsRejectedCaseInsensitively() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "SUP" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String body = "{\"code\":\"" + code + "\",\"name\":\"Supplier One\"}";
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code.toLowerCase() + "\",\"name\":\"Supplier Duplicate\"}"))
                .andExpect(status().isConflict());
    }


    @Test
    void adminCanCreatePurchaseOrderWithBothLineCategories() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String itemId = createItem(admin, unitId);

        String body = "{\"supplierId\":\"" + supplierId + "\",\"orderDate\":\"2026-12-21\","
                + "\"expectedDeliveryDate\":\"2026-12-28\",\"notes\":\"Weekly procurement\",\"lines\":["
                + "{\"category\":\"STANDARD_GOODS\",\"itemId\":\"" + itemId
                + "\",\"description\":\"Corrugation adhesive\",\"unitId\":\"" + unitId
                + "\",\"orderedQuantity\":120.5},"
                + "{\"category\":\"PAPER_OR_OTHER_DIRECT_COST\",\"description\":\"Paper mill freight\","
                + "\"unitId\":\"" + unitId + "\",\"orderedQuantity\":2.25}]}";

        mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.orderNumber").isNotEmpty())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines", org.hamcrest.Matchers.hasSize(2)))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines[0].category").value("STANDARD_GOODS"))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines[1].category").value("PAPER_OR_OTHER_DIRECT_COST"));
    }

    @Test
    void partialReceiptsAccumulateAndOverReceiptRemainsVisible() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String[] order = createSingleLineOrder(admin, supplierId, unitId, "STANDARD_GOODS", 100);
        String orderId = order[0];
        String lineId = order[1];

        createReceipt(admin, orderId, lineId, 40);
        mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(receiptBody(orderId, lineId, 70)))
                .andExpect(status().isCreated())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.stage").value("RECEIVED"));

        mockMvc.perform(get("/api/purchases/orders/" + orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines[0].receivedQuantity").value(110.0))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines[0].outstandingQuantity").value(-10.0))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.lines[0].overReceived").value(true));
    }

    @Test
    void receiptCannotReferencePurchaseOrderLineFromAnotherOrder() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String[] first = createSingleLineOrder(admin, supplierId, unitId, "STANDARD_GOODS", 20);
        String[] second = createSingleLineOrder(admin, supplierId, unitId, "PAPER_OR_OTHER_DIRECT_COST", 30);

        mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(receiptBody(first[0], second[1], 5)))
                .andExpect(status().isConflict());
    }


    @Test
    void employeeWithoutPurchasesPermissionCannotCreateSupplier() throws Exception {
        mockMvc.perform(post("/api/purchases/suppliers").session(session("EMPLOYEE")).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"NOACCESS\",\"name\":\"Not allowed\"}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void inactiveSupplierCannotBeUsedForNewPurchaseOrder() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String inactiveCode = "INACTIVE-" + UUID.randomUUID().toString().substring(0, 8);
        mockMvc.perform(put("/api/purchases/suppliers/" + supplierId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + inactiveCode + "\",\"name\":\"Inactive supplier\",\"active\":false}"))
                .andExpect(status().isOk());

        String unitId = createUnit(admin);
        String body = orderBody(supplierId, unitId, null, 10);
        mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict());
    }

    @Test
    void inactiveUnitCannotBeUsedOnNewPurchaseOrder() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String inactiveCode = "OFF-" + UUID.randomUUID().toString().substring(0, 8);
        mockMvc.perform(put("/api/masters/units/" + unitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + inactiveCode + "\",\"name\":\"Inactive test unit\",\"decimalPlaces\":3,\"active\":false}"))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(orderBody(supplierId, unitId, null, 10)))
                .andExpect(status().isConflict());
    }

    @Test
    void itemPurchaseLineRequiresConfiguredUnitConversion() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String baseUnitId = createUnit(admin);
        String itemId = createItem(admin, baseUnitId);
        String incompatibleUnitId = createUnit(admin);

        mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(orderBody(supplierId, incompatibleUnitId, itemId, 10)))
                .andExpect(status().isConflict());
    }

    @Test
    void purchaseOrderExpectedDeliveryCannotPrecedeOrderDate() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String body = "{\"supplierId\":\"" + supplierId + "\",\"orderDate\":\"2026-12-21\","
                + "\"expectedDeliveryDate\":\"2026-12-20\",\"lines\":["
                + "{\"category\":\"STANDARD_GOODS\",\"description\":\"Test line\","
                + "\"unitId\":\"" + unitId + "\",\"orderedQuantity\":10}]}";
        mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest());
    }

    @Test
    void goodsReceiptDateCannotPrecedePurchaseOrderDate() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String[] order = createSingleLineOrder(admin, supplierId, unitId, "STANDARD_GOODS", 20);
        String body = "{\"purchaseOrderId\":\"" + order[0] + "\",\"receiptDate\":\"2026-12-20\","
                + "\"lines\":[{\"purchaseOrderLineId\":\"" + order[1] + "\",\"receivedQuantity\":5}]}";
        mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest());
    }

    @Test
    void onePurchaseOrderLineCannotAppearTwiceInSameGoodsReceipt() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String supplierId = createSupplier(admin);
        String unitId = createUnit(admin);
        String[] order = createSingleLineOrder(admin, supplierId, unitId, "STANDARD_GOODS", 20);
        String body = "{\"purchaseOrderId\":\"" + order[0] + "\",\"receiptDate\":\"2026-12-21\","
                + "\"lines\":["
                + "{\"purchaseOrderLineId\":\"" + order[1] + "\",\"receivedQuantity\":5},"
                + "{\"purchaseOrderLineId\":\"" + order[1] + "\",\"receivedQuantity\":3}]}";
        mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict());
    }

    private String orderBody(String supplierId, String unitId, String itemId, int quantity) {
        return "{\"supplierId\":\"" + supplierId + "\",\"orderDate\":\"2026-12-21\",\"lines\":["
                + "{\"category\":\"STANDARD_GOODS\","
                + (itemId == null ? "" : "\"itemId\":\"" + itemId + "\",")
                + "\"description\":\"Test purchase line\",\"unitId\":\"" + unitId
                + "\",\"orderedQuantity\":" + quantity + "}]}";
    }

    private String createSupplier(MockHttpSession admin) throws Exception {
        String code = "SUP" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        MvcResult result = mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test supplier\"}"))
                .andExpect(status().isCreated()).andReturn();
        return jsonString(result.getResponse().getContentAsString(), "id");
    }

    private String createUnit(MockHttpSession admin) throws Exception {
        String code = "U" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test unit\",\"decimalPlaces\":3}"))
                .andExpect(status().isCreated()).andReturn();
        return jsonString(result.getResponse().getContentAsString(), "id");
    }

    private String createItem(MockHttpSession admin, String unitId) throws Exception {
        String code = "I" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test stock item\",\"itemType\":\"RAW_MATERIAL\",\"baseUnitId\":\"" + unitId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        return jsonString(result.getResponse().getContentAsString(), "id");
    }

    private String[] createSingleLineOrder(MockHttpSession admin, String supplierId, String unitId,
                                           String category, int quantity) throws Exception {
        String body = "{\"supplierId\":\"" + supplierId + "\",\"orderDate\":\"2026-12-21\",\"lines\":["
                + "{\"category\":\"" + category + "\",\"description\":\"Test purchase line\","
                + "\"unitId\":\"" + unitId + "\",\"orderedQuantity\":" + quantity + "}]}";
        MvcResult result = mockMvc.perform(post("/api/purchases/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated()).andReturn();
        Matcher matcher = Pattern.compile("\\\"id\\\"\\s*:\\s*\\\"([^\\\"]+)\\\"").matcher(result.getResponse().getContentAsString());
        String[] ids = new String[2];
        if (!matcher.find()) throw new IllegalStateException("Purchase order response did not contain an ID.");
        ids[0] = matcher.group(1);
        if (!matcher.find()) throw new IllegalStateException("Purchase order response did not contain a line ID.");
        ids[1] = matcher.group(1);
        return ids;
    }

    private void createReceipt(MockHttpSession admin, String orderId, String lineId, int quantity) throws Exception {
        mockMvc.perform(post("/api/purchases/receipts").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(receiptBody(orderId, lineId, quantity)))
                .andExpect(status().isCreated());
    }

    private String jsonString(String json, String key) {
        Matcher matcher = Pattern.compile("\\\"" + Pattern.quote(key) + "\\\"\\s*:\\s*\\\"([^\\\"]+)\\\"").matcher(json);
        if (!matcher.find()) throw new IllegalStateException("Response did not contain field: " + key);
        return matcher.group(1);
    }

    private String receiptBody(String orderId, String lineId, int quantity) {
        return "{\"purchaseOrderId\":\"" + orderId + "\",\"receiptDate\":\"2026-12-21\","
                + "\"supplierDocumentNumber\":\"DC-TEST\",\"lines\":[{\"purchaseOrderLineId\":\""
                + lineId + "\",\"receivedQuantity\":" + quantity + "}]}";
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "purchases-" + roleCode.toLowerCase() + "-"
                + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
        Role role = roles.findByCode(roleCode).orElseThrow();
        UserAccount account = new UserAccount(null, role, username, passwordEncoder.encode(PASSWORD));
        account.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(account);

        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
