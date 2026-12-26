package com.factoryerp.admin;

import com.factoryerp.audit.AuditEventRepository;
import com.factoryerp.audit.AuditService;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.junit.jupiter.api.BeforeEach;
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

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Admin dashboard activity tests against the disposable PostgreSQL service
 * created by CI. This class is disabled without the migration-test DB URL.
 */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class AdminDashboardActivityIntegrationTest {

    private static final String TEST_PASSWORD = "Dashboard-Test-Password-25!";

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
    @Autowired private UserAccountRepository accounts;
    @Autowired private RoleRepository roles;
    @Autowired private AuditEventRepository auditEvents;
    @Autowired private AuditService auditService;

    @BeforeEach
    void clearDisposableBusinessData() {
        auditEvents.deleteAllInBatch();
        accounts.deleteAllInBatch();
    }

    @Test
    void adminCanReadSafeRecentActivityButEmployeeCannot() throws Exception {
        Fixture fixture = fixture();
        UUID entityId = UUID.randomUUID();
        auditService.record(fixture.admin().getId(), "EMPLOYEE_UPDATED", "EMPLOYEE", entityId,
                "Integration test update",
                Map.of("phone", "DO_NOT_EXPOSE_BEFORE_SECRET"),
                Map.of("phone", "DO_NOT_EXPOSE_AFTER_SECRET"));

        MockHttpSession adminSession = login(fixture.admin().getUsername(), TEST_PASSWORD);
        mockMvc.perform(get("/api/admin/dashboard/activity").session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.limit").value(20))
                .andExpect(jsonPath("$.items.length()").value(1))
                .andExpect(jsonPath("$.items[0].action").value("EMPLOYEE_UPDATED"))
                .andExpect(jsonPath("$.items[0].entityType").value("EMPLOYEE"))
                .andExpect(jsonPath("$.items[0].entityId").value(entityId.toString()))
                .andExpect(jsonPath("$.items[0].actor").value(fixture.admin().getUsername()))
                .andExpect(jsonPath("$.items[0].reason").value("Integration test update"));

        MvcResult adminResponse = mockMvc.perform(get("/api/admin/dashboard/activity").session(adminSession))
                .andExpect(status().isOk())
                .andReturn();
        String body = adminResponse.getResponse().getContentAsString();
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("DO_NOT_EXPOSE_BEFORE_SECRET"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("DO_NOT_EXPOSE_AFTER_SECRET"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("beforeData"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("afterData"));

        MockHttpSession employeeSession = login(fixture.employee().getUsername(), TEST_PASSWORD);
        mockMvc.perform(get("/api/admin/dashboard/activity").session(employeeSession))
                .andExpect(status().isForbidden());
    }

    @Test
    void ceoCanReadOnlyTheThreeDashboardSurfacesWithoutEmployeeOrAuditModuleAccess() throws Exception {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 12);
        Role ceoRole = roles.findByCode("CEO").orElseThrow();
        UserAccount ceo = new UserAccount(null, ceoRole, "dashboard-ceo-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        ceo.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        ceo = accounts.saveAndFlush(ceo);
        MockHttpSession ceoSession = login(ceo.getUsername(), TEST_PASSWORD);

        mockMvc.perform(get("/api/admin/dashboard/summary").session(ceoSession))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/admin/dashboard/activity").session(ceoSession))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/admin/dashboard/operations").session(ceoSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.maintenancePreventiveMaintenance.activeMachines").isNumber())
                .andExpect(jsonPath("$.maintenancePreventiveMaintenance.activeSchedules").isNumber())
                .andExpect(jsonPath("$.maintenancePreventiveMaintenance.dueSchedules").isNumber())
                .andExpect(jsonPath("$.maintenancePreventiveMaintenance.overdueSchedules").isNumber())
                .andExpect(jsonPath("$.maintenancePreventiveMaintenance.unresolvedFailedInspections").isNumber());

        mockMvc.perform(get("/api/employees").session(ceoSession))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/audit/SALES_ORDER/" + UUID.randomUUID()).session(ceoSession))
                .andExpect(status().isForbidden());
    }

    @Test
    void activityFeedDefaultsToTwentyAndCapsRequestedLimitAtFifty() throws Exception {
        Fixture fixture = fixture();
        for (int i = 0; i < 55; i++) {
            auditService.record(fixture.admin().getId(), "TEST_EVENT_" + i, "TEST_ENTITY",
                    UUID.randomUUID(), "Bounded feed test", null, null);
        }
        MockHttpSession adminSession = login(fixture.admin().getUsername(), TEST_PASSWORD);

        mockMvc.perform(get("/api/admin/dashboard/activity").session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.limit").value(20))
                .andExpect(jsonPath("$.items.length()").value(20));

        mockMvc.perform(get("/api/admin/dashboard/activity").param("limit", "500").session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.limit").value(50))
                .andExpect(jsonPath("$.items.length()").value(50));

        mockMvc.perform(get("/api/admin/dashboard/activity").param("limit", "0").session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.limit").value(1))
                .andExpect(jsonPath("$.items.length()").value(1));
    }

    @Test
    void adminCanFilterAndPaginateAuditEventsWithoutReceivingSnapshots() throws Exception {
        Fixture fixture = fixture();
        UUID targetEntityId = UUID.randomUUID();
        UUID otherEntityId = UUID.randomUUID();
        auditService.record(fixture.admin().getId(), "EMPLOYEE_UPDATED", "EMPLOYEE",
                targetEntityId, "Profile correction",
                Map.of("phone", "PRIVATE_BEFORE_VALUE"),
                Map.of("phone", "PRIVATE_AFTER_VALUE"));
        auditService.record(fixture.admin().getId(), "ACCOUNT_DISABLED", "USER_ACCOUNT",
                otherEntityId, "Access removed", null, null);

        MockHttpSession adminSession = login(fixture.admin().getUsername(), TEST_PASSWORD);
        Instant from = Instant.now().minusSeconds(60);
        Instant to = Instant.now().plusSeconds(60);
        MvcResult filtered = mockMvc.perform(get("/api/admin/audit/events")
                        .param("action", "employee_updated")
                        .param("entityType", "employee")
                        .param("entityId", targetEntityId.toString())
                        .param("actor", fixture.admin().getUsername())
                        .param("from", from.toString())
                        .param("to", to.toString())
                        .param("size", "1")
                        .session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.page").value(0))
                .andExpect(jsonPath("$.size").value(1))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.items.length()").value(1))
                .andExpect(jsonPath("$.items[0].action").value("EMPLOYEE_UPDATED"))
                .andExpect(jsonPath("$.items[0].entityId").value(targetEntityId.toString()))
                .andExpect(jsonPath("$.items[0].actor").value(fixture.admin().getUsername()))
                .andReturn();

        String body = filtered.getResponse().getContentAsString();
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("PRIVATE_BEFORE_VALUE"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("PRIVATE_AFTER_VALUE"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("beforeData"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("afterData"));

        mockMvc.perform(get("/api/admin/audit/events")
                        .param("size", "1")
                        .session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(2))
                .andExpect(jsonPath("$.totalPages").value(2))
                .andExpect(jsonPath("$.hasNext").value(true));

        mockMvc.perform(get("/api/admin/audit/events")
                        .param("size", "500")
                        .session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.size").value(100))
                .andExpect(jsonPath("$.items.length()").value(2));

        MockHttpSession employeeSession = login(fixture.employee().getUsername(), TEST_PASSWORD);
        mockMvc.perform(get("/api/admin/audit/events").session(employeeSession))
                .andExpect(status().isForbidden());
    }

    @Test
    void auditExplorerRejectsInvalidPageAndTimeRange() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession adminSession = login(fixture.admin().getUsername(), TEST_PASSWORD);

        mockMvc.perform(get("/api/admin/audit/events")
                        .param("page", "-1")
                        .session(adminSession))
                .andExpect(status().isBadRequest());

        mockMvc.perform(get("/api/admin/audit/events")
                        .param("from", "2026-12-23T12:00:00Z")
                        .param("to", "2026-12-23T12:00:00Z")
                        .session(adminSession))
                .andExpect(status().isBadRequest());
    }

    @Test
    void existingAdminSummaryContractRemainsAvailable() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession adminSession = login(fixture.admin().getUsername(), TEST_PASSWORD);

        mockMvc.perform(get("/api/admin/dashboard/summary").session(adminSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.activeEmployees").exists())
                .andExpect(jsonPath("$.attendanceToday").exists());
    }

    private Fixture fixture() {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 12);
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();

        UserAccount admin = new UserAccount(null, adminRole, "dashboard-admin-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        admin.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        admin = accounts.saveAndFlush(admin);

        UserAccount employee = new UserAccount(null, employeeRole, "dashboard-employee-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        employee.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        employee = accounts.saveAndFlush(employee);

        return new Fixture(admin, employee);
    }

    private MockHttpSession login(String username, String password) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login")
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"" + username + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }

    private record Fixture(UserAccount admin, UserAccount employee) {}
}
