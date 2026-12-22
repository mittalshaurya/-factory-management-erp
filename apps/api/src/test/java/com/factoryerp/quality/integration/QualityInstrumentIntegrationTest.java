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

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class QualityInstrumentIntegrationTest {
    private static final String PASSWORD = "Instrument-Integration-Password-25!";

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
    void cleanInstrumentFixtures() {
        jdbc.update("DELETE FROM instrument_calibrations WHERE instrument_id IN " +
                "(SELECT id FROM quality_instruments WHERE instrument_location = 'Quality Test')");
        jdbc.update("DELETE FROM quality_instruments WHERE instrument_location = 'Quality Test'");
    }

    @Test
    void adminCanRegisterInstrumentAndRecordCalibrationHistory() throws Exception {
        String username = "instrument-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        MvcResult instrumentResult = mockMvc.perform(post("/api/quality/instruments")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"instrumentName":"Digital moisture meter","manufacturer":"Factory test","instrumentLocation":"Quality Test"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.instrumentName").value("Digital moisture meter"))
                .andReturn();
        String instrumentId = com.jayway.jsonpath.JsonPath.read(
                instrumentResult.getResponse().getContentAsString(), "$.id");

        mockMvc.perform(post("/api/quality/instruments/" + instrumentId + "/calibrations")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"certificateNumber":"CERT-QA-001","calibrationDate":"2026-12-01","dueDate":"2027-12-01","reviewDate":"2026-12-15"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.certificateNumber").value("CERT-QA-001"));

        mockMvc.perform(post("/api/quality/instruments/" + instrumentId + "/calibrations")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"certificateNumber":"CERT-QA-INVALID","calibrationDate":"2027-01-01","dueDate":"2026-12-01"}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(get("/api/quality/instruments/" + instrumentId).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.instrumentName").value("Digital moisture meter"))
                .andExpect(jsonPath("$.calibrations.length()").value(1))
                .andExpect(jsonPath("$.calibrations[0].dueDate").value("2027-12-01"))
                .andExpect(jsonPath("$.calibrations[0].reviewedByUsername").value(username));
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login")
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
