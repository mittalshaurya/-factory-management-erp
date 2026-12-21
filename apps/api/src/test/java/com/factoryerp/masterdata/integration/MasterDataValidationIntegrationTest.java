package com.factoryerp.masterdata.integration;

import com.factoryerp.audit.AuditEvent;
import com.factoryerp.audit.AuditEventRepository;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.security.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.security.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Additional Master Data acceptance checks. Only runs against the disposable
 * PostgreSQL database provisioned for CI; it never targets a developer database.
 */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class MasterDataValidationIntegrationTest {
    private static final String PASSWORD = "Master-Data-Rules-Password-25!";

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
    @Autowired private AuditEventRepository auditEvents;

    @Test
    void validationRejectsInvalidPrecisionAndCodes() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();

        mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"UNIT%s","name":"Invalid precision","decimalPlaces":7}
                                """.formatted(suffix)))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"BAD CODE %s","name":"Invalid code","decimalPlaces":2}
                                """.formatted(suffix)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void inactiveUnitCannotBeUsedAndUnitWithActiveItemCannotBeDeactivated() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();
        String referencedUnitId = createUnit(admin, "REF" + suffix);
        createItem(admin, "ITEMREF" + suffix, referencedUnitId);

        mockMvc.perform(put("/api/masters/units/" + referencedUnitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"REF%s","name":"Referenced unit","decimalPlaces":2,"active":false}
                                """.formatted(suffix)))
                .andExpect(status().isConflict());

        String unusedUnitCode = "UNUSED" + suffix;
        String unusedUnitId = createUnit(admin, unusedUnitCode);
        mockMvc.perform(put("/api/masters/units/" + unusedUnitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Unused unit","decimalPlaces":2,"active":false}
                                """.formatted(unusedUnitCode)))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"INACTIVE%s","name":"Inactive base item","baseUnitId":"%s"}
                                """.formatted(suffix, unusedUnitId)))
                .andExpect(status().isConflict());
    }

    @Test
    void alternateConversionsArePositiveUniqueAndPreventChangingTheBaseUnit() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();
        String baseUnitId = createUnit(admin, "BASE" + suffix);
        String alternateUnitId = createUnit(admin, "ALT" + suffix);
        String replacementUnitId = createUnit(admin, "NEW" + suffix);
        String itemId = createItem(admin, "CONV" + suffix, baseUnitId);

        String conversionBody = """
                {"unitId":"%s","factorToBase":12.500000}
                """.formatted(alternateUnitId);
        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(conversionBody))
                .andExpect(status().isCreated());

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(conversionBody))
                .andExpect(status().isConflict());

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"unitId":"%s","factorToBase":2}
                                """.formatted(baseUnitId)))
                .andExpect(status().isConflict());

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"unitId":"%s","factorToBase":0}
                                """.formatted(replacementUnitId)))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/masters/items/" + itemId + "/conversions").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"unitId":"%s","factorToBase":1.0000001}
                                """.formatted(replacementUnitId)))
                .andExpect(status().isBadRequest());

        mockMvc.perform(put("/api/masters/items/" + itemId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"CONV%s","name":"Conversion item","baseUnitId":"%s"}
                                """.formatted(suffix, replacementUnitId)))
                .andExpect(status().isConflict());
    }

    @Test
    void locationWithActiveChildCannotBeDeactivated() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();
        String parentCode = "PARENT" + suffix;
        String parentId = createLocation(admin, parentCode, null);
        createLocation(admin, "CHILD" + suffix, parentId);

        mockMvc.perform(put("/api/masters/locations/" + parentId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Parent","locationType":"AREA","active":false}
                                """.formatted(parentCode)))
                .andExpect(status().isConflict());
    }

    @Test
    void itemAndLocationCodesAreUniqueIgnoringCase() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();
        String unitId = createUnit(admin, "DUPUNIT" + suffix);
        String itemCode = "DUPITEM" + suffix;
        createItem(admin, itemCode, unitId);

        mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Duplicate item","baseUnitId":"%s"}
                                """.formatted(itemCode.toLowerCase(), unitId)))
                .andExpect(status().isConflict());

        String locationCode = "DUPLOC" + suffix;
        createLocation(admin, locationCode, null);
        mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Duplicate location","locationType":"AREA"}
                                """.formatted(locationCode.toLowerCase())))
                .andExpect(status().isConflict());
    }

    @Test
    void employeeCannotWriteMasterData() throws Exception {
        MockHttpSession employee = session("EMPLOYEE");
        mockMvc.perform(post("/api/masters/units").session(employee).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"DENIED%s","name":"Denied unit","decimalPlaces":2}
                                """.formatted(suffix())))
                .andExpect(status().isForbidden());
    }

    @Test
    void createAndUpdateWritesAuditedBeforeAndAfterSnapshots() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = suffix();
        String code = "AUDIT" + suffix;
        String unitId = createUnit(admin, code);

        List<AuditEvent> afterCreate = auditEvents.findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc(
                "UNIT_OF_MEASURE", UUID.fromString(unitId));
        AuditEvent created = afterCreate.stream()
                .filter(event -> "MASTER_UNIT_CREATED".equals(event.getAction()))
                .findFirst()
                .orElseThrow(() -> new AssertionError("Unit creation audit event was not written."));
        assertNotNull(created.getActor());
        assertNull(created.getBeforeData());
        assertEquals(code, created.getAfterData().get("code"));
        assertEquals("Unit of measure created", created.getReason());

        mockMvc.perform(put("/api/masters/units/" + unitId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Updated audit unit","decimalPlaces":3,"active":true}
                                """.formatted(code)))
                .andExpect(status().isOk());

        List<AuditEvent> afterUpdate = auditEvents.findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc(
                "UNIT_OF_MEASURE", UUID.fromString(unitId));
        AuditEvent updated = afterUpdate.stream()
                .filter(event -> "MASTER_UNIT_UPDATED".equals(event.getAction()))
                .findFirst()
                .orElseThrow(() -> new AssertionError("Unit update audit event was not written."));
        assertEquals("Kilogram", updated.getBeforeData().get("name"));
        assertEquals("Updated audit unit", updated.getAfterData().get("name"));
    }

    private String createUnit(MockHttpSession admin, String code) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Kilogram","decimalPlaces":2}
                                """.formatted(code)))
                .andExpect(status().isCreated())
                .andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createItem(MockHttpSession admin, String code, String baseUnitId) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"%s","name":"Test item","baseUnitId":"%s"}
                                """.formatted(code, baseUnitId)))
                .andExpect(status().isCreated())
                .andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private String createLocation(MockHttpSession admin, String code, String parentId) throws Exception {
        String json = parentId == null
                ? """
                  {"code":"%s","name":"Test location","locationType":"AREA"}
                  """.formatted(code)
                : """
                  {"code":"%s","name":"Test location","locationType":"RACK","parentId":"%s"}
                  """.formatted(code, parentId);
        MvcResult result = mockMvc.perform(post("/api/masters/locations").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(json))
                .andExpect(status().isCreated())
                .andReturn();
        return responseId(result.getResponse().getContentAsString());
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "md-rules-" + roleCode.toLowerCase() + "-" + suffix();
        Role role = roles.findByCode(roleCode).orElseThrow();
        UserAccount account = new UserAccount(null, role, username, passwordEncoder.encode(PASSWORD));
        account.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(account);

        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"username":"%s","password":"%s"}
                                """.formatted(username, PASSWORD)))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }

    private static String suffix() {
        return UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase();
    }

    private static String responseId(String json) {
        Matcher matcher = Pattern.compile("\"id\":\"([0-9a-fA-F-]{36})\"").matcher(json);
        if (!matcher.find()) throw new AssertionError("Expected an id in API response: " + json);
        return matcher.group(1);
    }
}
