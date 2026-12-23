package com.factoryerp.employee.integration;

import com.factoryerp.attendance.AttendanceService;
import com.factoryerp.audit.AuditEvent;
import com.factoryerp.audit.AuditEventRepository;
import com.factoryerp.employee.domain.AttendanceRecord;
import com.factoryerp.employee.domain.AttendanceStatus;
import com.factoryerp.employee.domain.Department;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.domain.EmploymentStatus;
import com.factoryerp.employee.repository.AttendanceRecordRepository;
import com.factoryerp.employee.repository.DepartmentRepository;
import com.factoryerp.employee.repository.EmployeeDailyRateRepository;
import com.factoryerp.employee.repository.EmployeeQrCodeRepository;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.employee.service.EmployeeQrService;
import com.factoryerp.employee.service.EmployeeService;
import com.factoryerp.security.AccountService;
import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.common.FactoryBusinessDate;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * End-to-end persistence and security checks against the disposable PostgreSQL
 * database provisioned by GitHub Actions. This class is disabled unless the
 * dedicated migration-test connection is supplied.
 */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class EmployeeUserManagementIntegrationTest {

    private static final String TEST_PASSWORD = "Integration-Test-Password-25!";

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", () -> schemaUrl(System.getenv("ERP_MIGRATION_TEST_DB_URL"), "employee_it"));
        registry.add("spring.datasource.username", () -> System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"));
        registry.add("spring.datasource.password", () -> System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"));
        registry.add("spring.flyway.enabled", () -> true);
        registry.add("spring.flyway.schemas", () -> "employee_it");
        registry.add("spring.flyway.default-schema", () -> "employee_it");
        registry.add("spring.jpa.hibernate.ddl-auto", () -> "none");
        registry.add("erp.bootstrap.admin.enabled", () -> false);
    }

    private static String schemaUrl(String baseUrl, String schema) {
        return baseUrl + (baseUrl.contains("?") ? "&" : "?") + "currentSchema=" + schema;
    }

    @Autowired private MockMvc mockMvc;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private EmployeeRepository employees;
    @Autowired private DepartmentRepository departments;
    @Autowired private EmployeeDailyRateRepository dailyRates;
    @Autowired private UserAccountRepository accounts;
    @Autowired private RoleRepository roles;
    @Autowired private AttendanceRecordRepository attendanceRecords;
    @Autowired private EmployeeQrCodeRepository qrCodes;
    @Autowired private AuditEventRepository auditEvents;
    @Autowired private EmployeeService employeeService;
    @Autowired private AttendanceService attendanceService;
    @Autowired private EmployeeQrService qrService;
    @Autowired private AccountService accountService;

    @BeforeEach
    void clearDisposableBusinessData() {
        // Ensure the disposable database schema exists before repositories issue cleanup SQL.
        // This is intentionally explicit: the migration test and Spring test context share
        // the CI PostgreSQL service, and test setup must not depend on auto-config ordering.
        Flyway.configure()
                .dataSource(
                        schemaUrl(System.getenv("ERP_MIGRATION_TEST_DB_URL"), "employee_it"),
                        System.getenv("ERP_MIGRATION_TEST_DB_USERNAME"),
                        System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD"))
                .locations("classpath:db/migration")
                .schemas("employee_it")
                .defaultSchema("employee_it")
                .cleanDisabled(true)
                .load()
                .migrate();

        // Delete in foreign-key order; retain migration-owned departments/roles/permissions.
        auditEvents.deleteAllInBatch();
        attendanceRecords.deleteAllInBatch();
        qrCodes.deleteAllInBatch();
        dailyRates.deleteAllInBatch();
        accounts.deleteAllInBatch();
        employees.deleteAllInBatch();
    }

    @Test
    void employeeRoleCanOnlyUseOwnProfileAndCannotReadEmployeeDirectory() throws Exception {
        Fixture fixture = fixture();

        MockHttpSession session = login(fixture.employeeAccount().getUsername(), TEST_PASSWORD);

        mockMvc.perform(get("/api/employees").session(session))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/employees/me").session(session))
                .andExpect(status().isOk());
    }

    @Test
    void disablingAnAccountInvalidatesItsExistingSession() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession session = login(fixture.employeeAccount().getUsername(), TEST_PASSWORD);

        accountService.setEnabled(fixture.employeeAccount().getId(), false, fixture.admin().getId());

        mockMvc.perform(get("/api/auth/me").session(session))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void resettingAPasswordInvalidatesOldSessionAndForcesChangeOnNewLogin() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession previousSession = login(fixture.employeeAccount().getUsername(), TEST_PASSWORD);
        String replacementPassword = "Replacement-Password-25!";

        accountService.resetPassword(fixture.employeeAccount().getId(),
                replacementPassword, fixture.admin().getId());

        mockMvc.perform(get("/api/auth/me").session(previousSession))
                .andExpect(status().isUnauthorized());

        UserAccount refreshed = accounts.findById(fixture.employeeAccount().getId()).orElseThrow();
        assertTrue(refreshed.isPasswordChangeRequired());
        assertTrue(passwordEncoder.matches(replacementPassword, refreshed.getPasswordHash()));

        MockHttpSession forcedChangeSession = login(fixture.employeeAccount().getUsername(), replacementPassword);
        mockMvc.perform(get("/api/employees/me").session(forcedChangeSession))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/auth/change-password")
                        .session(forcedChangeSession)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"currentPassword": "%s", "newPassword": "Employee-New-Password-25!"}
                                """.formatted(replacementPassword)))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/employees/me").session(forcedChangeSession))
                .andExpect(status().isOk());

        UserAccount afterChange = accounts.findById(fixture.employeeAccount().getId()).orElseThrow();
        assertFalse(afterChange.isPasswordChangeRequired());
        assertTrue(passwordEncoder.matches("Employee-New-Password-25!", afterChange.getPasswordHash()));
    }

    @Test
    void archiveAndRestorePreserveAttendanceButDoNotRestoreLoginOrQrAccess() {
        Fixture fixture = fixture();
        LocalDate attendanceDate = FactoryBusinessDate.today().minusDays(1);
        attendanceService.create(fixture.employee().getId(), attendanceDate,
                AttendanceStatus.PRESENT, "Integration test", fixture.admin().getId());
        EmployeeQrService.QrView issuedQr = qrService.issue(
                fixture.employee().getId(), fixture.admin().getId());

        employeeService.archive(fixture.employee().getId(), fixture.admin().getId(), "Integration test archive");

        Employee archived = employees.findById(fixture.employee().getId()).orElseThrow();
        assertEquals(EmploymentStatus.ARCHIVED, archived.getEmploymentStatus());
        assertFalse(accounts.findById(fixture.employeeAccount().getId()).orElseThrow().isEnabled());
        assertTrue(qrCodes.findByQrPayloadAndRevokedAtIsNull(issuedQr.qrPayload()).isEmpty());
        assertEquals(1, attendanceRecords.findAllByEmployeeIdAndAttendanceDateBetweenOrderByAttendanceDate(
                fixture.employee().getId(), attendanceDate, attendanceDate).size());

        employeeService.restore(fixture.employee().getId(), fixture.admin().getId(), "Integration test restore");

        Employee restored = employees.findById(fixture.employee().getId()).orElseThrow();
        assertEquals(EmploymentStatus.ACTIVE, restored.getEmploymentStatus());
        assertFalse(accounts.findById(fixture.employeeAccount().getId()).orElseThrow().isEnabled());
        assertTrue(qrCodes.findByQrPayloadAndRevokedAtIsNull(issuedQr.qrPayload()).isEmpty());
        assertEquals(1, attendanceRecords.findAllByEmployeeIdAndAttendanceDateBetweenOrderByAttendanceDate(
                fixture.employee().getId(), attendanceDate, attendanceDate).size());

        List<String> actions = auditEvents
                .findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc("EMPLOYEE", fixture.employee().getId())
                .stream().map(AuditEvent::getAction).toList();
        assertTrue(actions.contains("EMPLOYEE_ARCHIVED"));
        assertTrue(actions.contains("EMPLOYEE_RESTORED"));
    }

    @Test
    void databaseUniqueConstraintRejectsDuplicateAttendanceForSameEmployeeAndDate() {
        Fixture fixture = fixture();
        LocalDate date = FactoryBusinessDate.today().minusDays(1);
        attendanceService.create(fixture.employee().getId(), date, AttendanceStatus.PRESENT,
                "First record", fixture.admin().getId());

        AttendanceRecord duplicate = new AttendanceRecord(fixture.employee(), date,
                AttendanceStatus.ABSENT, "Duplicate", fixture.admin());
        assertThrows(DataIntegrityViolationException.class,
                () -> attendanceRecords.saveAndFlush(duplicate));
    }

    @Test
    void employeeCreationAndAuditAreRolledBackWhenInitialWageIsInvalid() {
        Fixture fixture = fixture();
        long employeeCountBefore = employees.count();
        long auditCountBefore = auditEvents.count();
        LocalDate joiningDate = FactoryBusinessDate.today().minusDays(10);

        EmployeeService.EmployeeRequest invalidRequest = new EmployeeService.EmployeeRequest(
                "Rollback Test Employee", "Test address", null, null, "Operator",
                "PRODUCTION", joiningDate, new BigDecimal("700.00"), joiningDate.minusDays(1));

        assertThrows(IllegalArgumentException.class,
                () -> employeeService.create(invalidRequest, fixture.admin().getId()));

        assertEquals(employeeCountBefore, employees.count());
        assertEquals(auditCountBefore, auditEvents.count());
    }

    private Fixture fixture() {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        Department department = departments.findByCodeAndActiveTrue("PRODUCTION").orElseThrow();
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();

        Employee employee = employees.saveAndFlush(new Employee(
                "IT-" + suffix,
                "Integration Employee " + suffix,
                "Test address",
                null,
                null,
                "Operator",
                department,
                LocalDate.of(2020, 1, 1)));

        UserAccount admin = new UserAccount(null, adminRole, "it-admin-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        admin.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        admin = accounts.saveAndFlush(admin);

        UserAccount employeeAccount = new UserAccount(employee, employeeRole, "it-employee-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        employeeAccount.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        employeeAccount = accounts.saveAndFlush(employeeAccount);

        return new Fixture(employee, admin, employeeAccount);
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

    private record Fixture(Employee employee, UserAccount admin, UserAccount employeeAccount) {}
}
