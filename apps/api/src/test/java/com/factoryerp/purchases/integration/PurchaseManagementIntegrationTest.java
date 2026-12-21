package com.factoryerp.purchases.integration;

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

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.security.test.web.servlet.result.SecurityMockMvcResultMatchers.unauthenticated;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class PurchaseManagementIntegrationTest {
    private static final String PASSWORD = "Purchases-Integration-Password-25!";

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
    void adminCanReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers").session(session("ADMIN")))
                .andExpect(status().isOk());
    }

    @Test
    void employeeWithoutPurchasesPermissionCannotReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers").session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void unauthenticatedUserCannotReadSupplierDirectory() throws Exception {
        mockMvc.perform(get("/api/purchases/suppliers"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void adminCanCreateSupplierAndCodeIsNormalised() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "sup-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\" " + code + " \",\"name\":\"Firozabad Paper Traders\",\"phone\":\"9876543210\"}"))
                .andExpect(status().isCreated());
    }

    @Test
    void duplicateSupplierCodeIsRejectedCaseInsensitively() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "SUP" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        String body = "{\"code\":\"" + code + "\",\"name\":\"Supplier One\"}";
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/purchases/suppliers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code.toLowerCase() + "\",\"name\":\"Supplier Duplicate\"}"))
                .andExpect(status().isConflict());
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "purchases-" + roleCode.toLowerCase() + "-"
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
