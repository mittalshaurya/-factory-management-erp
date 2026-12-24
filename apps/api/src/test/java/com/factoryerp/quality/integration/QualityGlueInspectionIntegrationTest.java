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

import java.util.UUID;
import java.util.stream.IntStream;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class QualityGlueInspectionIntegrationTest {
    private static final String PASSWORD = "Glue-Integration-Password-25!";
    private UUID fixtureAccountId;

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        Flyway.configure()
                .dataSource(System.getenv("ERP_MIGRATION_TEST_DB_URL"),
                        System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"),
                        System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"))
                .locations("classpath:db/migration")
                .cleanDisabled(true)
                .load()
                .migrate();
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
    void cleanGlueInspectionFixtures() {
        if (fixtureAccountId == null) return;
        jdbc.update("""
                DELETE FROM glue_inspection_entries
                WHERE glue_report_id IN (SELECT id FROM glue_inspection_reports WHERE prepared_by_account_id = ?)
                """, fixtureAccountId);
        jdbc.update("DELETE FROM glue_inspection_reports WHERE prepared_by_account_id = ?", fixtureAccountId);
    }

    @Test
    void adminCanSubmitAndRetrieveTwelveHourlyGlueRows() throws Exception {
        String username = "glue-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        admin = accounts.saveAndFlush(admin);
        fixtureAccountId = admin.getId();
        MockHttpSession session = login(username);

        String[] times = {"9-10 AM", "10-11 AM", "11 AM-12 PM", "12-1 PM", "1-2 PM", "2-3 PM",
                "3-4 PM", "4-5 PM", "5-6 PM", "6-7 PM", "7-8 PM", "8-9 PM"};
        String entries = IntStream.range(0, times.length)
                .mapToObj(i -> "{\"rowNumber\":" + (i + 1) + ",\"timeLabel\":\"" + times[i]
                        + "\",\"starchValue\":\"sample\",\"casticValue\":\"sample\","
                        + "\"borexValue\":\"sample\",\"waterValue\":\"sample\","
                        + "\"tankViscosity\":\"sample\",\"jelPointValue\":\"sample\","
                        + "\"tankTemperature\":\"sample\",\"corrugationViscosity\":\"sample\","
                        + "\"panelTemperature\":\"sample\",\"itemName\":\"sample\","
                        + "\"productionValue\":\"sample\"}")
                .collect(java.util.stream.Collectors.joining(","));

        MvcResult created = mockMvc.perform(post("/api/quality/glue-inspections")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"reportDate":"2026-12-21","authorisedByLabel":"In-charge placeholder",
                                 "entries":[%s]}
                                """.formatted(entries)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.entries.length()").value(12))
                .andExpect(jsonPath("$.entries[0].timeLabel").value("9-10 AM"))
                .andExpect(jsonPath("$.entries[11].timeLabel").value("8-9 PM"))
                .andReturn();
        String id = com.jayway.jsonpath.JsonPath.read(created.getResponse().getContentAsString(), "$.id");

        mockMvc.perform(get("/api/quality/glue-inspections/" + id).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.entries.length()").value(12));

        mockMvc.perform(get("/api/quality/glue-inspections?reportDate=2026-12-21").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].id").value(id));
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
