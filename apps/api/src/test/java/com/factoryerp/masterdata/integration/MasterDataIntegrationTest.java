package com.factoryerp.masterdata.integration;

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
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Runs only against the disposable PostgreSQL service supplied by CI. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class MasterDataIntegrationTest {
    private static final String PASSWORD = "Master-Data-Integration-Password-25!";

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
    void adminCanReadUnitsOfMeasure() throws Exception {
        mockMvc.perform(get("/api/masters/units").session(session("ADMIN")))
                .andExpect(status().isOk());
    }

    @Test
    void employeeCannotReadMasterDataEvenWhenLoggedIn() throws Exception {
        mockMvc.perform(get("/api/masters/units").session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminCanCreateUnitAndCodeIsNormalised() throws Exception {
        String code = "u" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        mockMvc.perform(post("/api/masters/units").session(session("ADMIN")).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\" " + code + " \",\"name\":\"Kilogram\",\"decimalPlaces\":3}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.code").value(code.toUpperCase()));
    }

    @Test
    void duplicateUnitCodeIsRejectedWithoutCreatingAnotherRecord() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "DUP" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String body = "{\"code\":\"" + code + "\",\"name\":\"Unit\",\"decimalPlaces\":2}";
        mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body.toLowerCase()))
                .andExpect(status().isConflict());
    }

    @Test
    void itemCreationAddsExactlyOneBaseUnitConversion() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String unitCode = "U" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult unitResult = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + unitCode + "\",\"name\":\"Test unit\",\"decimalPlaces\":2}"))
                .andExpect(status().isCreated()).andReturn();
        String unitId = responseId(unitResult.getResponse().getContentAsString());

        String itemCode = "ITEM" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult itemResult = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + itemCode + "\",\"name\":\"Test item\",\"baseUnitId\":\""
                                + unitId + "\",\"category\":\"Raw material\",\"itemType\":\"RAW_MATERIAL\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.itemType").value("RAW_MATERIAL")).andReturn();
        String itemId = responseId(itemResult.getResponse().getContentAsString());

        mockMvc.perform(get("/api/masters/items/" + itemId + "/conversions").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", org.hamcrest.Matchers.hasSize(1)))
                .andExpect(jsonPath("$[0].baseUnit").value(true))
                .andExpect(jsonPath("$[0].factorToBase").value(1.0));
    }

    @Test
    void locationAncestorCycleIsRejected() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult parentResult = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"P" + suffix + "\",\"name\":\"Parent\",\"locationType\":\"AREA\"}"))
                .andExpect(status().isCreated()).andReturn();
        String parentId = responseId(parentResult.getResponse().getContentAsString());
        MvcResult childResult = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"C" + suffix + "\",\"name\":\"Child\",\"locationType\":\"RACK\",\"parentId\":\""
                                + parentId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        String childId = responseId(childResult.getResponse().getContentAsString());

        mockMvc.perform(put("/api/masters/locations/" + parentId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"P" + suffix + "\",\"name\":\"Parent\",\"locationType\":\"AREA\",\"parentId\":\""
                                + childId + "\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void rejectsInvalidPrecisionAndInactiveBaseUnit() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"BAD" + suffix + "\",\"name\":\"Invalid\",\"decimalPlaces\":7}"))
                .andExpect(status().isBadRequest());

        String unitId = createUnit(admin, "INACTIVE" + suffix);
        mockMvc.perform(put("/api/masters/units/" + unitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"INACTIVE" + suffix + "\",\"name\":\"Inactive unit\",\"decimalPlaces\":2,\"active\":false}"))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"ITEM" + suffix + "\",\"name\":\"Invalid base item\",\"baseUnitId\":\"" + unitId + "\",\"itemType\":\"RAW_MATERIAL\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void alternateConversionMustBePositiveAndPreventsBaseUnitChange() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String baseUnitId = createUnit(admin, "BASE" + suffix);
        String alternateUnitId = createUnit(admin, "ALT" + suffix);
        String itemId = createItem(admin, "ITEM" + suffix, baseUnitId);

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"unitId\":\"" + alternateUnitId + "\",\"factorToBase\":0}"))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"unitId\":\"" + alternateUnitId + "\",\"factorToBase\":25.5}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.factorToBase").value(25.5))
                .andExpect(jsonPath("$.baseUnit").value(false));

        mockMvc.perform(put("/api/masters/items/" + itemId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"ITEM" + suffix + "\",\"name\":\"Test item\",\"baseUnitId\":\"" + alternateUnitId + "\",\"itemType\":\"RAW_MATERIAL\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void inUseUnitAndParentLocationCannotBeDeactivated() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String unitId = createUnit(admin, "USED" + suffix);
        createItem(admin, "ITEM" + suffix, unitId);

        mockMvc.perform(put("/api/masters/units/" + unitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"USED" + suffix + "\",\"name\":\"Used unit\",\"decimalPlaces\":2,\"active\":false}"))
                .andExpect(status().isConflict());

        String parentId = createLocation(admin, "PARENT" + suffix, null);
        createLocation(admin, "CHILD" + suffix, parentId);

        mockMvc.perform(put("/api/masters/locations/" + parentId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"PARENT" + suffix + "\",\"name\":\"Parent\",\"locationType\":\"AREA\",\"active\":false}"))
                .andExpect(status().isConflict());
    }

    private String createUnit(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test unit\",\"decimalPlaces\":2}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createItem(MockHttpSession admin, String code, String baseUnitId) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test item\",\"baseUnitId\":\"" + baseUnitId + "\",\"itemType\":\"RAW_MATERIAL\"}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createLocation(MockHttpSession admin, String code, String parentId) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"Test location\",\"locationType\":\"AREA\""
                                + (parentId == null ? "" : ",\"parentId\":\"" + parentId + "\"") + "}"))
                .andExpect(status().isCreated()).andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private static String responseId(String json) {
        Matcher matcher = Pattern.compile("\\\"id\\\":\\\"([0-9a-fA-F-]{36})\\\"").matcher(json);
        if (!matcher.find()) {
            throw new AssertionError("Expected an id in API response: " + json);
        }
        return matcher.group(1);
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "md-" + roleCode.toLowerCase() + "-"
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