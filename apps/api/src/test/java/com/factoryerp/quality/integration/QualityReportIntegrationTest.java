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
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class QualityReportIntegrationTest {
    private static final String PASSWORD = "Quality-Integration-Password-25!";

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        // Migrate here so the schema exists before Hibernate builds repositories.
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

    private static final List<String> JOB_CARD_FIXTURES = List.of(
            "QC-JOB-001", "QC-FAIL-001", "QC-REVIEW-001",
            "QC-NO-TIME-001", "QC-INSPECTOR-001", "QC-NA-001", "QC-DUP-001");

    @BeforeEach
    void createProductionJobCardFixtures() {
        jdbc.update("DELETE FROM production_job_cards WHERE job_card_number IN (?, ?, ?, ?, ?, ?, ?)",
                JOB_CARD_FIXTURES.toArray());
        for (String jobCardNumber : JOB_CARD_FIXTURES) {
            jdbc.update("""
                    INSERT INTO production_job_cards
                        (id, job_card_number, sales_order_reference, specification_version,
                         specification_snapshot, planned_quantity, quantity_unit, material_ready, status)
                    VALUES (?, ?, ?, 'TEST-SPEC-1', '{}', 1, 'BOXES', FALSE, 'PLANNED')
                    """, UUID.randomUUID(), jobCardNumber, "TEST-SO-" + jobCardNumber);
        }
    }

    @AfterEach
    void removeQualityReportFixturesBeforeEmployeeIntegrationTests() {
        jdbc.update("""
                DELETE FROM quality_admin_reviews
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN (?, ?, ?, ?, ?, ?, ?)))
                """, "QC-JOB-001", "QC-FAIL-001", "QC-REVIEW-001", "QC-NO-TIME-001", "QC-INSPECTOR-001", "QC-NA-001", "QC-DUP-001");
        jdbc.update("""
                DELETE FROM quality_secondary_inspections
                WHERE case_id IN (SELECT id FROM quality_special_attention_cases
                    WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN (?, ?, ?, ?, ?, ?, ?)))
                """, "QC-JOB-001", "QC-FAIL-001", "QC-REVIEW-001", "QC-NO-TIME-001", "QC-INSPECTOR-001", "QC-NA-001", "QC-DUP-001");
        jdbc.update("""
                DELETE FROM quality_special_attention_cases
                WHERE report_id IN (SELECT id FROM quality_reports WHERE job_card_reference IN (?, ?, ?, ?, ?, ?, ?))
                """, "QC-JOB-001", "QC-FAIL-001", "QC-REVIEW-001", "QC-NO-TIME-001", "QC-INSPECTOR-001", "QC-NA-001", "QC-DUP-001");
        jdbc.update("DELETE FROM quality_reports WHERE job_card_reference IN (?, ?, ?, ?, ?, ?, ?)",
                JOB_CARD_FIXTURES.toArray());
        jdbc.update("DELETE FROM production_job_cards WHERE job_card_number IN (?, ?, ?, ?, ?, ?, ?)",
                JOB_CARD_FIXTURES.toArray());
    }

    @Test
    void reportSubmissionRejectsUnknownProductionJobCardReference() throws Exception {
        String username = "quality-unknown-job-" + UUID.randomUUID().toString().substring(0, 8);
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
                                  "formType":"BOARD_LINE_INSPECTION",
                                  "reportDate":"2026-12-25",
                                  "jobCardReference":"QC-MISSING-001",
                                  "observations":[
                                    {"parameterCode":"board_size","observationSlot":1,"valueText":"A"},
                                    {"parameterCode":"board_size","observationSlot":2,"valueText":"B"},
                                    {"parameterCode":"board_size","observationSlot":3,"valueText":"C"},
                                    {"parameterCode":"board_size","observationSlot":4,"valueText":"D"},
                                    {"parameterCode":"board_size","observationSlot":5,"valueText":"E"}
                                  ]
                                }
                                """))
                .andExpect(status().isNotFound());
    }

    @Test
    void adminCanSubmitAndRetrieveAReportWithFiveIndependentObservations() throws Exception {
        String username = "quality-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);

        MockHttpSession session = login(username);
        String body = """
                {
                  "formType": "BOARD_LINE_INSPECTION",
                  "reportDate": "2026-12-21",
                  "jobCardReference": "QC-JOB-001",
                  "jobName": "Test carton",
                  "batchReference": "BATCH-001",
                  "shiftLabel": "DAY",
                  "remarks": "Source form remarks are retained",
                  "reportTime": "10:30",
                  "observations": [
                    {"parameterCode":"board_size","observationSlot":1,"valueText":"100 x 200 x 300","observedAt":"2026-12-21T10:30:00Z"},
                    {"parameterCode":"board_size","observationSlot":2,"valueText":"101 x 200 x 300","observedAt":"2026-12-21T10:45:00Z"},
                    {"parameterCode":"board_size","observationSlot":3,"valueText":"100 x 201 x 300","observedAt":"2026-12-21T11:00:00Z"},
                    {"parameterCode":"board_size","observationSlot":4,"valueText":"100 x 200 x 301","observedAt":"2026-12-21T11:15:00Z"},
                    {"parameterCode":"board_size","observationSlot":5,"valueText":"100 x 200 x 300","observedAt":"2026-12-21T11:30:00Z"}
                  ]
                }
                """;

        MvcResult created = mockMvc.perform(post("/api/quality/reports")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.formType").value("BOARD_LINE_INSPECTION"))
                .andExpect(jsonPath("$.status").value("SUBMITTED"))
                .andExpect(jsonPath("$.remarks").value("Source form remarks are retained"))
                .andExpect(jsonPath("$.inspectorAccountId").value(admin.getId().toString()))
                .andExpect(jsonPath("$.observations.length()").value(5))
                .andExpect(jsonPath("$.observations[0].observedAt").value("2026-12-21T10:30:00Z"))
                .andReturn();

        String reportId = com.jayway.jsonpath.JsonPath.read(
                created.getResponse().getContentAsString(), "$.id");
        assertNotNull(reportId);

        mockMvc.perform(get("/api/quality/reports/" + reportId).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.jobCardReference").value("QC-JOB-001"))
                .andExpect(jsonPath("$.remarks").value("Source form remarks are retained"))
                .andExpect(jsonPath("$.observations.length()").value(5))
                .andExpect(jsonPath("$.observations[0].observationSlot").value(1))
                .andExpect(jsonPath("$.observations[4].observationSlot").value(5));
    }

    @Test
    void failedObservationCreatesAnOpenSpecialAttentionCaseForAdmin() throws Exception {
        String username = "quality-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        String body = """
                {
                  "formType": "JALI_INSPECTION",
                  "reportDate": "2026-12-21",
                  "jobCardReference": "QC-FAIL-001",
                  "observations": [
                    {"parameterCode":"required_length","observationSlot":1,"valueText":"100 mm","observedAt":"2026-12-21T10:30:00Z","deviationStatus":"FAIL","deviationNote":"Outside source tolerance"},
                    {"parameterCode":"required_length","observationSlot":2,"valueText":"100 mm","observedAt":"2026-12-21T10:45:00Z"},
                    {"parameterCode":"required_length","observationSlot":3,"valueText":"100 mm","observedAt":"2026-12-21T11:00:00Z"},
                    {"parameterCode":"required_length","observationSlot":4,"valueText":"100 mm","observedAt":"2026-12-21T11:15:00Z"},
                    {"parameterCode":"required_length","observationSlot":5,"valueText":"100 mm","observedAt":"2026-12-21T11:30:00Z"}
                  ]
                }
                """;

        mockMvc.perform(post("/api/quality/reports")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("FLAGGED"));

        mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].jobCardReference").value("QC-FAIL-001"))
                .andExpect(jsonPath("$[0].status").value("OPEN"));
    }

    @Test
    void secondaryInspectionIsRetainedAndAdminReviewClosesTheCase() throws Exception {
        String username = "quality-reviewer-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        String body = """
                {
                  "formType": "JALI_INSPECTION",
                  "reportDate": "2026-12-21",
                  "jobCardReference": "QC-REVIEW-001",
                  "observations": [
                    {"parameterCode":"required_length","observationSlot":1,"valueText":"100 mm","observedAt":"2026-12-21T10:30:00Z","deviationStatus":"FAIL"},
                    {"parameterCode":"required_length","observationSlot":2,"valueText":"100 mm","observedAt":"2026-12-21T10:45:00Z"},
                    {"parameterCode":"required_length","observationSlot":3,"valueText":"100 mm","observedAt":"2026-12-21T11:00:00Z"},
                    {"parameterCode":"required_length","observationSlot":4,"valueText":"100 mm","observedAt":"2026-12-21T11:15:00Z"},
                    {"parameterCode":"required_length","observationSlot":5,"valueText":"100 mm","observedAt":"2026-12-21T11:30:00Z"}
                  ]
                }
                """;
        mockMvc.perform(post("/api/quality/reports").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());

        MvcResult queue = mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isOk()).andReturn();
        List<String> matchingCaseIds = com.jayway.jsonpath.JsonPath.read(
                queue.getResponse().getContentAsString(),
                "$[?(@.jobCardReference == 'QC-REVIEW-001')].caseId");
        String caseId = matchingCaseIds.getFirst();

        MvcResult secondary = mockMvc.perform(post(
                        "/api/quality/special-attention/" + caseId + "/secondary-inspections")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "reportDetails": {"sampleReview":"Retained second inspection"},
                                  "inspectorDecision":"RECOMMEND_PASS",
                                  "decisionReason":"Secondary inspection recommends release"
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.inspectorDecision").value("RECOMMEND_PASS"))
                .andReturn();
        String secondaryId = com.jayway.jsonpath.JsonPath.read(
                secondary.getResponse().getContentAsString(), "$.id");

        mockMvc.perform(post("/api/quality/special-attention/" + caseId + "/admin-reviews")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "secondaryInspectionId": "%s",
                                  "action": "ACCEPT_PASS",
                                  "reason": "Admin reviewed the secondary inspection"
                                }
                                """.formatted(secondaryId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.resultingStatus").value("PASSED"))
                .andExpect(jsonPath("$.reason").value("Admin reviewed the secondary inspection"));
    }

    @Test
    void jobInspectionEndpointRejectsGlueTimeSeriesForms() throws Exception {
        String username = "quality-form-admin-" + UUID.randomUUID().toString().substring(0, 8);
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
                                  "formType":"GLUE_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-NOT-A-JOB-001",
                                  "observations":[
                                    {"parameterCode":"starch","observationSlot":1,"valueText":"sample","observedAt":"2026-12-21T10:30:00Z"},
                                    {"parameterCode":"starch","observationSlot":2,"valueText":"sample","observedAt":"2026-12-21T10:45:00Z"},
                                    {"parameterCode":"starch","observationSlot":3,"valueText":"sample","observedAt":"2026-12-21T11:00:00Z"},
                                    {"parameterCode":"starch","observationSlot":4,"valueText":"sample","observedAt":"2026-12-21T11:15:00Z"},
                                    {"parameterCode":"starch","observationSlot":5,"valueText":"sample","observedAt":"2026-12-21T11:30:00Z"}
                                  ]
                                }
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void reportSubmissionAllowsUnrecordedSampleTimesWhenTheSourceFormDoesNotSpecifyThem() throws Exception {
        String username = "quality-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/reports")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "formType":"BOARD_LINE_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-NO-TIME-001",
                                  "observations":[
                                    {"parameterCode":"board_size","observationSlot":1,"valueText":"A"},
                                    {"parameterCode":"board_size","observationSlot":2,"valueText":"B"},
                                    {"parameterCode":"board_size","observationSlot":3,"valueText":"C"},
                                    {"parameterCode":"board_size","observationSlot":4,"valueText":"D"},
                                    {"parameterCode":"board_size","observationSlot":5,"valueText":"E"}
                                  ]
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.observations[0].observedAt").value(org.hamcrest.Matchers.nullValue()));
    }

    @Test
    void notApplicableObservationMayBeRecordedWithoutInventingAValue() throws Exception {
        String username = "quality-na-admin-" + UUID.randomUUID().toString().substring(0, 8);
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
                                  "formType":"BOARD_LINE_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-NA-001",
                                  "observations":[
                                    {"parameterCode":"pasting_defects","observationSlot":1,"deviationStatus":"NOT_APPLICABLE"},
                                    {"parameterCode":"pasting_defects","observationSlot":2,"valueText":"None","deviationStatus":"PASS"},
                                    {"parameterCode":"pasting_defects","observationSlot":3,"valueText":"None","deviationStatus":"PASS"},
                                    {"parameterCode":"pasting_defects","observationSlot":4,"valueText":"None","deviationStatus":"PASS"},
                                    {"parameterCode":"pasting_defects","observationSlot":5,"valueText":"None","deviationStatus":"PASS"}
                                  ]
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.observations[0].deviationStatus").value("NOT_APPLICABLE"))
                .andExpect(jsonPath("$.observations[0].valueText").value(org.hamcrest.Matchers.nullValue()));
    }

    @Test
    void reportSubmissionRejectsDuplicateObservationSlots() throws Exception {
        String username = "quality-admin-" + UUID.randomUUID().toString().substring(0, 8);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        UserAccount admin = accounts.saveAndFlush(new UserAccount(
                null, adminRole, username, passwordEncoder.encode(PASSWORD)));
        admin.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(admin);
        MockHttpSession session = login(username);

        mockMvc.perform(post("/api/quality/reports")
                        .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "formType":"BOARD_LINE_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-DUP-001",
                                  "observations":[
                                    {"parameterCode":"board_size","observationSlot":1,"valueText":"A","observedAt":"2026-12-21T10:30:00Z"},
                                    {"parameterCode":"board_size","observationSlot":1,"valueText":"B","observedAt":"2026-12-21T10:30:00Z"},
                                    {"parameterCode":"board_size","observationSlot":3,"valueText":"C","observedAt":"2026-12-21T11:00:00Z"},
                                    {"parameterCode":"board_size","observationSlot":4,"valueText":"D","observedAt":"2026-12-21T11:15:00Z"},
                                    {"parameterCode":"board_size","observationSlot":5,"valueText":"E","observedAt":"2026-12-21T11:30:00Z"}
                                  ]
                                }
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void ordinaryEmployeeRoleCannotReadQualityRecordsOrForms() throws Exception {
        String username = "quality-employee-" + UUID.randomUUID().toString().substring(0, 8);
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();
        UserAccount employee = accounts.saveAndFlush(new UserAccount(
                null, employeeRole, username, passwordEncoder.encode(PASSWORD)));
        employee.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(employee);
        MockHttpSession session = login(username);

        mockMvc.perform(get("/api/quality/forms").session(session))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/quality/reports").session(session))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isForbidden());
    }

    @Test
    void qualityInspectorCanReadAndSubmitReportsButCannotReviewCases() throws Exception {
        String username = "quality-inspector-" + UUID.randomUUID().toString().substring(0, 8);
        Role inspectorRole = roles.findByCode("QUALITY_INSPECTOR").orElseThrow();
        UserAccount inspector = accounts.saveAndFlush(new UserAccount(
                null, inspectorRole, username, passwordEncoder.encode(PASSWORD)));
        inspector.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(inspector);
        MockHttpSession session = login(username);

        mockMvc.perform(get("/api/quality/forms").session(session))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/quality/reports").session(session))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/quality/reports").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "formType":"BOARD_LINE_INSPECTION",
                                  "reportDate":"2026-12-21",
                                  "jobCardReference":"QC-INSPECTOR-001",
                                  "observations":[
                                    {"parameterCode":"board_size","observationSlot":1,"valueText":"A"},
                                    {"parameterCode":"board_size","observationSlot":2,"valueText":"B"},
                                    {"parameterCode":"board_size","observationSlot":3,"valueText":"C"},
                                    {"parameterCode":"board_size","observationSlot":4,"valueText":"D"},
                                    {"parameterCode":"board_size","observationSlot":5,"valueText":"E"}
                                  ]
                                }
                                """))
                .andExpect(status().isCreated());

        // Inspector can see the attention queue and record secondary inspections,
        // but cannot read Admin-only review detail or create an Admin disposition.
        mockMvc.perform(get("/api/quality/special-attention").session(session))
                .andExpect(status().isOk());
        String arbitraryCaseId = UUID.randomUUID().toString();
        mockMvc.perform(get("/api/quality/special-attention/" + arbitraryCaseId
                        + "/secondary-inspections/latest").session(session))
                .andExpect(status().isForbidden());
        mockMvc.perform(post("/api/quality/special-attention/" + arbitraryCaseId + "/admin-reviews")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"action":"MARK_UNATTENDED","reason":"Inspector must not perform Admin disposition"}
                                """))
                .andExpect(status().isForbidden());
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
