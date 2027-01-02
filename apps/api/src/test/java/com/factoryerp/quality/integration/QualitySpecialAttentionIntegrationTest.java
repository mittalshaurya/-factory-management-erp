package com.factoryerp.quality.integration;

import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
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
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class QualitySpecialAttentionIntegrationTest {
    private static final String PASSWORD = "Special-Attention-Password-25!";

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

    @BeforeEach
    void createProductionJobCardFixtures() {
        jdbc.update("""
                DELETE FROM quality_admin_reviews
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-REVIEW-001')))
                """);
        jdbc.update("""
                DELETE FROM quality_secondary_inspections
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')))
                """);
        jdbc.update("""
                DELETE FROM quality_special_attention_cases
                WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001'))
                """);
        jdbc.update("DELETE FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')");
        jdbc.update("DELETE FROM production_job_cards WHERE job_card_number IN (?, ?)",
                "QC-REVIEW-001", "QC-UNATTENDED-001");
        for (String jobCardNumber : List.of("QC-REVIEW-001", "QC-UNATTENDED-001")) {
            jdbc.update("""
                    INSERT INTO production_job_cards
                        (id, job_card_number, sales_order_reference, specification_version,
                         specification_snapshot, planned_quantity, quantity_unit, material_ready, status)
                    VALUES (?, ?, ?, 'TEST-SPEC-1', '{}', 1, 'BOXES', FALSE, 'PLANNED')
                    """, UUID.randomUUID(), jobCardNumber, "TEST-SO-" + jobCardNumber);
        }
    }

    @AfterEach
    void cleanSpecialAttentionFixtures() {
        jdbc.update("""
                DELETE FROM quality_admin_reviews
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')))
                """);
        jdbc.update("""
                DELETE FROM quality_secondary_inspections
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')))
                """);
        jdbc.update("""
                DELETE FROM quality_special_attention_cases
                WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001'))
                """);
        jdbc.update("DELETE FROM quality_reports WHERE job_card_reference IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')");
        jdbc.update("DELETE FROM production_job_cards WHERE job_card_number IN ('QC-REVIEW-001', 'QC-UNATTENDED-001')");
    }

    @Test
    void adminCanRecordSecondaryInspectionAndOverrideItsRecommendation() throws Exception {
        String username = "attention-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        String reportBody = """
                {
                  "formType":"JALI_INSPECTION",
                  "reportDate":"2026-12-21",
                  "jobCardReference":"QC-REVIEW-001",
                  "observations":[
                    {"parameterCode":"required_length","observationSlot":1,"valueText":"100","observedAt":"2026-12-21T10:30:00Z","deviationStatus":"FAIL"},
                    {"parameterCode":"required_length","observationSlot":2,"valueText":"100","observedAt":"2026-12-21T10:45:00Z"},
                    {"parameterCode":"required_length","observationSlot":3,"valueText":"100","observedAt":"2026-12-21T11:00:00Z"},
                    {"parameterCode":"required_length","observationSlot":4,"valueText":"100","observedAt":"2026-12-21T11:15:00Z"},
                    {"parameterCode":"required_length","observationSlot":5,"valueText":"100","observedAt":"2026-12-21T11:30:00Z"}
                  ]
                }
                """;
        mockMvc.perform(post("/api/quality/reports").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(reportBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("FLAGGED"));

        MvcResult queue = mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isOk())
                .andReturn();
        List<String> matchingCaseIds = com.jayway.jsonpath.JsonPath.read(
                queue.getResponse().getContentAsString(), "$[?(@.jobCardReference == 'QC-REVIEW-001')].caseId");
        String caseId = matchingCaseIds.getFirst();

        MvcResult secondary = mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/secondary-inspections")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"reportDetails":{"sampleCount":5,"note":"Secondary review complete"},
                                 "inspectorDecision":"RECOMMEND_FAIL","decisionReason":"Defect remains"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.inspectorDecision").value("RECOMMEND_FAIL"))
                .andReturn();
        String secondaryId = com.jayway.jsonpath.JsonPath.read(
                secondary.getResponse().getContentAsString(), "$.id");

        mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/admin-reviews")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"secondaryInspectionId":"%s","action":"ACCEPT_PASS",
                                 "reason":"This must not silently contradict the Inspector recommendation"}
                                """.formatted(secondaryId)))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/admin-reviews")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"secondaryInspectionId":"%s","action":"OVERRIDE_PASS",
                                 "reason":"Admin reviewed the evidence and accepted the job"}
                                """.formatted(secondaryId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.resultingStatus").value("PASSED"));

        mockMvc.perform(get("/api/quality/special-attention?status=PASSED").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].jobCardReference").value("QC-REVIEW-001"))
                .andExpect(jsonPath("$[0].status").value("PASSED"));
        // No affected quantity has been traced yet, so the safe scope is the full Job Card.
        mockMvc.perform(get("/api/quality/special-attention?status=PASSED").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].holdScope").value("WHOLE_JOB_CARD"));

        // 18:45 UTC is 00:15 on 1 December in the factory's IST business calendar.
        jdbc.update("""
                UPDATE quality_special_attention_cases
                SET flagged_at = TIMESTAMPTZ '2026-11-30 18:45:00+00'
                WHERE report_id = (
                    SELECT id FROM quality_reports WHERE job_card_reference = 'QC-REVIEW-001'
                )
                """);

        mockMvc.perform(get("/api/quality/special-attention/monthly?year=2026&month=12").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.total").value(1))
                .andExpect(jsonPath("$.passed").value(1))
                .andExpect(jsonPath("$.failed").value(0))
                .andExpect(jsonPath("$.unattended").value(0));
    }

    @Test
    void adminCanExplicitlyCloseAnUnattendedCaseWithoutASecondaryInspection() throws Exception {
        String username = "unattended-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        String reportBody = """
                {
                  "formType":"JALI_INSPECTION",
                  "reportDate":"2026-12-21",
                  "jobCardReference":"QC-UNATTENDED-001",
                  "observations":[
                    {"parameterCode":"required_length","observationSlot":1,"valueText":"100","observedAt":"2026-12-21T10:30:00Z","deviationStatus":"FAIL"},
                    {"parameterCode":"required_length","observationSlot":2,"valueText":"100","observedAt":"2026-12-21T10:45:00Z"},
                    {"parameterCode":"required_length","observationSlot":3,"valueText":"100","observedAt":"2026-12-21T11:00:00Z"},
                    {"parameterCode":"required_length","observationSlot":4,"valueText":"100","observedAt":"2026-12-21T11:15:00Z"},
                    {"parameterCode":"required_length","observationSlot":5,"valueText":"100","observedAt":"2026-12-21T11:30:00Z"}
                  ]
                }
                """;
        mockMvc.perform(post("/api/quality/reports").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(reportBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("FLAGGED"));

        MvcResult queue = mockMvc.perform(get("/api/quality/special-attention?status=OPEN").session(session))
                .andExpect(status().isOk()).andReturn();
        List<String> matchingCaseIds = com.jayway.jsonpath.JsonPath.read(
                queue.getResponse().getContentAsString(), "$[?(@.jobCardReference == 'QC-UNATTENDED-001')].caseId");
        String caseId = matchingCaseIds.getFirst();

        mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/admin-reviews")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"action":"MARK_UNATTENDED","reason":"Admin recorded that no secondary inspection was completed"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.resultingStatus").value("UNATTENDED"));

        LocalDate businessDate = LocalDate.now(ZoneId.of("Asia/Kolkata"));
        jdbc.update("""
                UPDATE quality_special_attention_cases
                SET flagged_at = CURRENT_TIMESTAMP
                WHERE id = ?
                """, UUID.fromString(caseId));

        mockMvc.perform(get("/api/quality/special-attention/monthly?year=" + businessDate.getYear()
                        + "&month=" + businessDate.getMonthValue()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unattended").value(1));
    }

    @Test
    void adminCanMarkAnUnresolvedCaseUnattendedWithAnAuditedReason() throws Exception {
        String username = "attention-unattended-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/reports").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "formType":"JALI_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-UNATTENDED-001",
                                  "observations":[
                                    {"parameterCode":"required_length","observationSlot":1,"valueText":"100","observedAt":"2026-12-21T10:30:00Z","deviationStatus":"FAIL"},
                                    {"parameterCode":"required_length","observationSlot":2,"valueText":"100","observedAt":"2026-12-21T10:45:00Z"},
                                    {"parameterCode":"required_length","observationSlot":3,"valueText":"100","observedAt":"2026-12-21T11:00:00Z"},
                                    {"parameterCode":"required_length","observationSlot":4,"valueText":"100","observedAt":"2026-12-21T11:15:00Z"},
                                    {"parameterCode":"required_length","observationSlot":5,"valueText":"100","observedAt":"2026-12-21T11:30:00Z"}
                                  ]
                                }
                                """))
                .andExpect(status().isCreated());

        MvcResult queue = mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isOk()).andReturn();
        List<String> matchingCaseIds = com.jayway.jsonpath.JsonPath.read(
                queue.getResponse().getContentAsString(),
                "$[?(@.jobCardReference == 'QC-UNATTENDED-001')].caseId");
        String caseId = matchingCaseIds.getFirst();

        mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/admin-reviews")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"action":"MARK_UNATTENDED",
                                 "reason":"Admin confirmed the follow-up remained unresolved"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.resultingStatus").value("UNATTENDED"));

        mockMvc.perform(get("/api/quality/special-attention?status=UNATTENDED").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].jobCardReference").value("QC-UNATTENDED-001"))
                .andExpect(jsonPath("$[0].outcomeReason").value("Admin confirmed the follow-up remained unresolved"));
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }
}
