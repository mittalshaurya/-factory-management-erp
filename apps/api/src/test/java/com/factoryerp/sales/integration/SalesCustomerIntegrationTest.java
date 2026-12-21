package com.factoryerp.sales.integration;

import com.factoryerp.employee.domain.Department;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.repository.DepartmentRepository;
import com.factoryerp.employee.repository.EmployeeRepository;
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

import java.time.LocalDate;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.hamcrest.Matchers.hasItems;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** API and persistence checks against the disposable PostgreSQL service used by CI. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class SalesCustomerIntegrationTest {

    private static final String TEST_PASSWORD = "Integration-Test-Password-25!";

    @BeforeAll
    static void migrateDisposableDatabaseBeforeSpringContextStarts() {
        String url = System.getenv("ERP_MIGRATION_TEST_DB_URL");
        String username = System.getenv("ERP_MIGRATION_TEST_DB_USERNAME");
        String password = System.getenv("ERP_MIGRATION_TEST_DB_PASSWORD");
        if (url == null || url.isBlank() || username == null || username.isBlank() || password == null) {
            throw new IllegalStateException("Sales integration tests require the disposable PostgreSQL CI database.");
        }
        Flyway.configure()
                .dataSource(url, username, password)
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
    @Autowired private DepartmentRepository departments;
    @Autowired private EmployeeRepository employees;
    @Autowired private RoleRepository roles;
    @Autowired private UserAccountRepository accounts;

    @Test
    void adminCanCreateSearchUpdateAndDeactivateParasAndOthersCustomers() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession session = login(fixture.admin().getUsername());
        String suffix = UUID.randomUUID().toString().substring(0, 8);
        String parasName = "Paras Customer " + suffix;
        String othersName = "Other Customer " + suffix;

        MvcResult parasCreated = mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","category":"PARAS"}
                                """.formatted(parasName)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value(parasName))
                .andExpect(jsonPath("$.category").value("PARAS"))
                .andExpect(jsonPath("$.active").value(true))
                .andReturn();

        String parasJson = parasCreated.getResponse().getContentAsString();
        String parasId = stringValue(parasJson, "id");

        mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","category":"OTHERS"}
                                """.formatted(othersName)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.category").value("OTHERS"));

        mockMvc.perform(get("/api/sales/customers")
                        .session(session)
                        .param("category", "PARAS")
                        .param("active", "true")
                        .param("q", suffix))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].name").value(parasName));

        String updatedName = parasName + " Updated";
        long initialVersion = longValue(parasJson, "version");
        MvcResult updatedResult = mockMvc.perform(put("/api/sales/customers/{id}", parasId)
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","category":"PARAS","version":%d}
                                """.formatted(updatedName, initialVersion)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value(updatedName))
                .andReturn();
        long updatedVersion = longValue(updatedResult.getResponse().getContentAsString(), "version");

        mockMvc.perform(patch("/api/sales/customers/{id}/active", parasId)
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"active":false,"reason":"Integration test deactivation","version":%d}
                                """.formatted(updatedVersion)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.active").value(false));

        mockMvc.perform(get("/api/sales/customers")
                        .session(session)
                        .param("category", "PARAS")
                        .param("active", "false")
                        .param("q", suffix))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].active").value(false));

        mockMvc.perform(get("/api/audit/SALES_CUSTOMER/{id}", parasId).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].action", hasItems(
                        "SALES_CUSTOMER_CREATED", "SALES_CUSTOMER_UPDATED", "SALES_CUSTOMER_DEACTIVATED")));
    }

    @Test
    void employeeAssignedToSalesDepartmentDoesNotInheritSalesPermissions() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession session = login(fixture.salesEmployee().getUsername());

        mockMvc.perform(get("/api/sales/customers").session(session))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Unauthorised Customer","category":"PARAS"}
                                """))
                .andExpect(status().isForbidden());
    }

    @Test
    void staleCustomerUpdateIsRejectedWithoutOverwritingTheNewerValue() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession session = login(fixture.admin().getUsername());
        String name = "Concurrent Customer " + UUID.randomUUID().toString().substring(0, 8);

        MvcResult created = mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","category":"OTHERS"}
                                """.formatted(name)))
                .andExpect(status().isOk())
                .andReturn();
        String createdJson = created.getResponse().getContentAsString();
        String id = stringValue(createdJson, "id");
        long staleVersion = longValue(createdJson, "version");

        mockMvc.perform(put("/api/sales/customers/{id}", id)
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Newer Name","category":"OTHERS","version":%d}
                                """.formatted(staleVersion)))
                .andExpect(status().isOk());

        mockMvc.perform(put("/api/sales/customers/{id}", id)
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Stale Overwrite","category":"PARAS","version":%d}
                                """.formatted(staleVersion)))
                .andExpect(status().isConflict());

        mockMvc.perform(get("/api/sales/customers/{id}", id).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Newer Name"))
                .andExpect(jsonPath("$.category").value("OTHERS"));
    }

    @Test
    void rejectsBlankNamesAndUnknownCategories() throws Exception {
        Fixture fixture = fixture();
        MockHttpSession session = login(fixture.admin().getUsername());

        mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"   ","category":"PARAS"}
                                """))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/sales/customers")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Category Test","category":"UNKNOWN"}
                                """))
                .andExpect(status().isBadRequest());
    }

    private Fixture fixture() {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        Department sales = departments.findByCodeAndActiveTrue("SALES").orElseThrow();
        Role adminRole = roles.findByCode("ADMIN").orElseThrow();
        Role employeeRole = roles.findByCode("EMPLOYEE").orElseThrow();

        Employee employee = employees.saveAndFlush(new Employee(
                "IT-" + suffix, "Sales Integration Employee " + suffix, "Test address",
                null, null, "Sales", sales, LocalDate.of(2020, 1, 1)));

        UserAccount admin = new UserAccount(null, adminRole, "it-sales-admin-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        admin.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        admin = accounts.saveAndFlush(admin);

        UserAccount salesEmployee = new UserAccount(employee, employeeRole, "it-sales-employee-" + suffix,
                passwordEncoder.encode(TEST_PASSWORD));
        salesEmployee.changePassword(passwordEncoder.encode(TEST_PASSWORD));
        salesEmployee = accounts.saveAndFlush(salesEmployee);

        return new Fixture(admin, salesEmployee);
    }

    private MockHttpSession login(String username) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login")
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"username":"%s","password":"%s"}
                                """.formatted(username, TEST_PASSWORD)))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) result.getRequest().getSession(false);
    }

    private static String stringValue(String json, String field) {
        Matcher matcher = Pattern.compile("\"" + Pattern.quote(field) + "\"\\s*:\\s*\"([^\"]+)\"").matcher(json);
        if (!matcher.find()) throw new IllegalStateException("Missing JSON string field: " + field);
        return matcher.group(1);
    }

    private static long longValue(String json, String field) {
        Matcher matcher = Pattern.compile("\"" + Pattern.quote(field) + "\"\\s*:\\s*(\\d+)").matcher(json);
        if (!matcher.find()) throw new IllegalStateException("Missing JSON number field: " + field);
        return Long.parseLong(matcher.group(1));
    }

    private record Fixture(UserAccount admin, UserAccount salesEmployee) {}
}
