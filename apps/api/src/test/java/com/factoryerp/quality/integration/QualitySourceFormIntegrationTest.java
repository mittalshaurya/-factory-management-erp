package com.factoryerp.quality.integration;

import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class QualitySourceFormIntegrationTest {
    private static final String PASSWORD = "Quality-Source-Forms-Password-25!";
    private UUID fixtureAccountId;

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        Flyway.configure()
                .dataSource(System.getenv("ERP_MIGRATION_TEST_DB_URL"),
                        System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"),
                        System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"))
                .locations("classpath:db/migration").cleanDisabled(true).load().migrate();
        registry.add("spring.datasource.url", () -> System.getenv("ERP_MIGRATION_TEST_DB_URL"));
        registry.add("spring.datasource.username", () -> System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"));
        registry.add("spring.datasource.password", () -> System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"));
        registry.add("spring.flyway.enabled", () -> true);
        registry.add("spring.jpa.hibernate.ddl-auto", () -> "none");
        registry.add("erp.bootstrap.admin.enabled", () -> false);
    }

    @Autowired private MockMvc mockMvc;
    @Autowired private RoleRepository roles;
    @Autowired private UserAccountRepository accounts;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private JdbcTemplate jdbc;

    @AfterEach
    void cleanFixtures() {
        if (fixtureAccountId == null) return;
        jdbc.update("DELETE FROM incoming_kraft_paper_reels WHERE report_id IN (SELECT id FROM incoming_kraft_paper_reports WHERE inspector_account_id = ?)", fixtureAccountId);
        jdbc.update("DELETE FROM incoming_kraft_paper_reports WHERE inspector_account_id = ?", fixtureAccountId);
        jdbc.update("DELETE FROM quality_pdi_reports WHERE checker_account_id = ?", fixtureAccountId);
    }

    @Test
    void adminCanSubmitAndRetrievePdiAndIncomingKraftPaperForms() throws Exception {
        String username = "quality-source-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        admin = accounts.saveAndFlush(admin);
        fixtureAccountId = admin.getId();
        MockHttpSession session = login(username);

        MvcResult pdi = mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"customerName":"Sample Customer",
                                 "productName":"Corrugated Boxes","productionDate":"2026-12-20",
                                 "dispatchDate":"2026-12-22","invoiceNumber":"INV-001","truckNumber":"TRUCK-01",
                                 "boxChecks":{"damaged_boxes":"PASS","wet_boxes":"PASS"},
                                 "vehicleChecks":{"tarpaulin_condition":"PASS","rope_length":"PASS"},
                                 "defectCounts":{"critical":{"source_wording_unclear":1,"low_bursting_strength":1,"dimension_variation":0},"major":{"overlapping_flaps":1},"minor":{"dirty_boxes":2}}}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.dispatchDate").value("2026-12-22"))
                .andExpect(jsonPath("$.checkerUsername").value(username))
                .andExpect(jsonPath("$.boxChecks.damaged_boxes").value("PASS"))
                .andExpect(jsonPath("$.defectCounts.critical.source_wording_unclear").value(1))
                .andExpect(jsonPath("$.defectCounts.critical.low_bursting_strength").value(1))
                .andReturn();
        String pdiId = com.jayway.jsonpath.JsonPath.read(pdi.getResponse().getContentAsString(), "$.id");
        mockMvc.perform(get("/api/quality/source-forms/pdi/" + pdiId).session(session))
                .andExpect(status().isOk()).andExpect(jsonPath("$.truckNumber").value("TRUCK-01"))
                .andExpect(jsonPath("$.checkerUsername").value(username));
        MvcResult pdiHistory = mockMvc.perform(get("/api/quality/source-forms/pdi?dispatchDate=2026-12-22&search=TRUCK-01").session(session))
                .andExpect(status().isOk()).andReturn();
        List<?> matchingPdi = com.jayway.jsonpath.JsonPath.read(
                pdiHistory.getResponse().getContentAsString(),
                "$[?(@.truckNumber == 'TRUCK-01')]");
        assertEquals(1, matchingPdi.size());
        assertEquals(username, com.jayway.jsonpath.JsonPath.read(
                pdiHistory.getResponse().getContentAsString(),
                "$[?(@.truckNumber == 'TRUCK-01')][0].checkerUsername"));

        MvcResult kraft = mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"millName":"Sample Mill",
                                 "invoicePackingSlip":"PACK-001","receivedDate":"2026-12-22",
                                 "mentionedGsm":"120","mentionedBf":"UNRECORDED","averageGsm":"117.6",
                                 "cobbValue":"43","rctValue":"82","ashPercentage":null,
                                 "reels":[
                                   {"rowNumber":1,"reelNumber":"20912","sizeInch":"61","weightKg":"894","actualGsm":"122","actualBf":null},
                                   {"rowNumber":2,"reelNumber":"20910","sizeInch":"61","weightKg":"880","actualGsm":"116","actualBf":null}
                                 ]}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.receivedDate").value("2026-12-22"))
                .andExpect(jsonPath("$.inspectorUsername").value(username))
                .andExpect(jsonPath("$.reels.length()").value(2))
                .andExpect(jsonPath("$.reels[0].reelNumber").value("20912"))
                .andReturn();
        String kraftId = com.jayway.jsonpath.JsonPath.read(kraft.getResponse().getContentAsString(), "$.id");
        mockMvc.perform(get("/api/quality/source-forms/incoming-kraft-paper/" + kraftId).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.averageGsm").value("117.6"))
                .andExpect(jsonPath("$.inspectorUsername").value(username))
                .andExpect(jsonPath("$.reels.length()").value(2));
        MvcResult kraftHistory = mockMvc.perform(get("/api/quality/source-forms/incoming-kraft-paper?receivedDate=2026-12-22&search=20912").session(session))
                .andExpect(status().isOk()).andReturn();
        List<?> matchingKraft = com.jayway.jsonpath.JsonPath.read(
                kraftHistory.getResponse().getContentAsString(),
                "$[?(@.invoicePackingSlip == 'PACK-001')]");
        assertEquals(1, matchingKraft.size());
        assertEquals(username, com.jayway.jsonpath.JsonPath.read(
                kraftHistory.getResponse().getContentAsString(),
                "$[?(@.invoicePackingSlip == 'PACK-001')][0].inspectorUsername"));
        Number reelCount = com.jayway.jsonpath.JsonPath.read(
                kraftHistory.getResponse().getContentAsString(),
                "$[?(@.invoicePackingSlip == 'PACK-001')][0].reels.length()");
        assertEquals(2, reelCount.intValue());
    }

    @Test
    void qualityInspectorCanSubmitSourceFormsButOrdinaryEmployeeCannotReadThem() throws Exception {
        String inspectorUsername = "quality-source-inspector-" + UUID.randomUUID().toString().substring(0, 8);
        Role inspectorRole = roles.findByCode("QUALITY_INSPECTOR").orElseThrow();
        UserAccount inspector = accounts.saveAndFlush(new UserAccount(
                null, inspectorRole, inspectorUsername, passwordEncoder.encode(PASSWORD)));
        inspector.changePassword(passwordEncoder.encode(PASSWORD));
        inspector = accounts.saveAndFlush(inspector);
        fixtureAccountId = inspector.getId();

        MockHttpSession inspectorSession = login(inspectorUsername);
        mockMvc.perform(post("/api/quality/source-forms/pdi").session(inspectorSession).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"customerName":"Inspector test","productionDate":"2026-12-20","dispatchDate":"2026-12-22",
                                 "boxChecks":{"damaged_boxes":"PASS"},
                                 "vehicleChecks":{"truck_cleanliness":"PASS"},
                                 "defectCounts":{"critical":{"low_bursting_strength":0},"major":{"mixed_boxes":0},"minor":{"dirty_boxes":0}}}
                                """))
                .andExpect(status().isCreated());

        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper")
                        .session(inspectorSession).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"receivedDate":"2026-12-22","millName":"Inspector Mill",
                                 "reels":[{"rowNumber":1,"reelNumber":"INSPECTOR-REEL"}]}
                                """))
                .andExpect(status().isCreated());

        String employeeUsername = "quality-source-employee-" + UUID.randomUUID().toString().substring(0, 8);
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();
        UserAccount employee = accounts.saveAndFlush(new UserAccount(
                null, employeeRole, employeeUsername, passwordEncoder.encode(PASSWORD)));
        employee.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(employee);
        MockHttpSession employeeSession = login(employeeUsername);
        mockMvc.perform(get("/api/quality/source-forms/pdi").session(employeeSession))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/quality/source-forms/incoming-kraft-paper").session(employeeSession))
                .andExpect(status().isForbidden());
        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper").session(employeeSession).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"receivedDate\":\"2026-12-22\",\"reels\":[{\"rowNumber\":1}]}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(post("/api/quality/source-forms/pdi").session(employeeSession).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productionDate\":\"2026-12-20\",\"dispatchDate\":\"2026-12-22\"}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void pdiRejectsNegativeDefectCountsAndDispatchBeforeProduction() throws Exception {
        String username = "quality-source-validation-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"customerName":"Missing source dates"}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-20","dispatchDate":"2026-12-22","defectCounts":{"critical":{"low_bursting_strength":-1}}}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-22",
                                 "dispatchDate":"2026-12-21"}
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void pdiRejectsUnknownChecklistRowsAndInvalidChecklistStatuses() throws Exception {
        String username = "quality-source-checks-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-20","dispatchDate":"2026-12-22","boxChecks":{"invented_check":"PASS"}}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-20","dispatchDate":"2026-12-22","vehicleChecks":{"truck_cleanliness":"UNKNOWN"}}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-20","dispatchDate":"2026-12-22","defectCounts":{"minor":{"invented_row":1}}}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/pdi").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productionDate":"2026-12-20","dispatchDate":"2026-12-22","defectCounts":{"critical":{"dimension_variation":1.5}}}
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void incomingKraftPaperRejectsDuplicateReelRowNumbers() throws Exception {
        String username = "quality-source-duplicate-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        fixtureAccountId = admin.getId();

        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper").session(login(username)).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"millName":"Missing received date","reels":[{"rowNumber":1}]}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper").session(login(username)).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"receivedDate":"2026-12-22","reels":[
                                  {"rowNumber":1,"reelNumber":"A"},
                                  {"rowNumber":1,"reelNumber":"B"}
                                ]}
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void incomingKraftPaperRejectsReelRowsOutsideSourceFormRange() throws Exception {
        String username = "quality-source-reel-range-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"receivedDate":"2026-12-22","reels":[{"rowNumber":0}]}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/source-forms/incoming-kraft-paper").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"receivedDate":"2026-12-22","reels":[{"rowNumber":201}]}
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void sourceFormHistoryRejectsOverlongSearchTerms() throws Exception {
        String username = "quality-source-search-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);
        String tooLong = "x".repeat(121);

        mockMvc.perform(get("/api/quality/source-forms/pdi").param("search", tooLong).session(session))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/quality/source-forms/incoming-kraft-paper").param("search", tooLong).session(session))
                .andExpect(status().isBadRequest());
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
