package com.factoryerp.masterdata.integration;

import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.integration.maintenance.MaintenanceMachineAvailabilityLookup;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.flywaydb.core.Flyway;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.UUID;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Runs only against the disposable PostgreSQL service supplied by CI. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class MachineRegistryIntegrationTest {
    private static final String PASSWORD = "Machine-Registry-Integration-Password-26!";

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
    @Autowired private MaintenanceMachineAvailabilityLookup machineAvailability;

    @Test
    void adminCreatesMachineWithPermanentOpaqueQrAndTechnicianCanResolveIt() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult created = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(machineJson("M-" + suffix, "Corrugator " + suffix)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.machineCode").value(("M-" + suffix).toUpperCase()))
                .andExpect(jsonPath("$.name").value("Corrugator " + suffix))
                .andExpect(jsonPath("$.qrPayload").isString())
                .andReturn();

        String qrPayload = responseString(created, "qrPayload");
        UUID.fromString(qrPayload);
        MockHttpSession technician = session("MAINTENANCE_TECHNICIAN");
        mockMvc.perform(get("/api/maintenance/machines/qr/" + qrPayload).session(technician))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.machine.machineCode").value(("M-" + suffix).toUpperCase()))
                .andExpect(jsonPath("$.machine.qrPayload").value(qrPayload))
                .andExpect(jsonPath("$.machine.active").value(true));
    }

    @Test
    void machineCodesAreCaseInsensitiveAndCannotBeReused() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "DUP-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Test machine")))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code.toLowerCase(), "Duplicate")))
                .andExpect(status().isConflict());
    }

    @Test
    void maintenanceTechnicianCannotCreateOrEditMachineMaster() throws Exception {
        MockHttpSession technician = session("MAINTENANCE_TECHNICIAN");
        String code = "NO-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        mockMvc.perform(post("/api/masters/machines").session(technician).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Denied machine")))
                .andExpect(status().isForbidden());
    }

    @Test
    void ordinaryEmployeeCannotResolveMachineQr() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "QR-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult created = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Restricted machine")))
                .andExpect(status().isCreated()).andReturn();
        String qrPayload = responseString(created, "qrPayload");
        mockMvc.perform(get("/api/maintenance/machines/qr/" + qrPayload).session(session("EMPLOYEE")))
                .andExpect(status().isForbidden());
    }

    @Test
    void machineDeactivationPreservesQrAndHistoricalLookup() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "OFF-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult created = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Inactive machine")))
                .andExpect(status().isCreated()).andReturn();
        String id = responseString(created, "id");
        String qrPayload = responseString(created, "qrPayload");

        mockMvc.perform(put("/api/masters/machines/" + id).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Inactive machine\",\"machineType\":\"PRODUCTION\",\"active\":false,\"machineCode\":\"CHANGED\",\"qrPayload\":\"00000000-0000-4000-8000-000000000000\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.qrPayload").value(qrPayload))
                .andExpect(jsonPath("$.active").value(false));

        mockMvc.perform(get("/api/maintenance/machines/qr/" + qrPayload).session(session("MAINTENANCE_TECHNICIAN")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.machine.active").value(false));

        mockMvc.perform(post("/api/maintenance/breakdowns").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"machineReference\":\"" + code + "\",\"problemDescription\":\"Inactive machine legacy bypass\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void adminManagesPreventiveScheduleAndTechnicianRecordsInspection() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "PM-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult createdMachine = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Preventive test machine")))
                .andExpect(status().isCreated()).andReturn();
        String machineId = responseString(createdMachine, "id");
        String qrPayload = responseString(createdMachine, "qrPayload");

        MvcResult createdSchedule = mockMvc.perform(post("/api/maintenance/machines/" + machineId + "/schedules")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Hydraulic inspection\",\"instructions\":\"Check hoses\","
                                + "\"intervalDays\":30,\"nextDueDate\":\"2026-12-26\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.intervalDays").value(30)).andReturn();
        String scheduleId = responseString(createdSchedule, "id");

        MockHttpSession technician = session("MAINTENANCE_TECHNICIAN");
        mockMvc.perform(post("/api/maintenance/machines/" + machineId + "/schedules")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Unauthorized schedule\",\"intervalDays\":7,"
                                + "\"nextDueDate\":\"2026-12-26\"}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/maintenance/schedules/" + scheduleId + "/inspections")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"result\":\"FAIL\",\"notes\":\"Leak found\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.result").value("FAIL"));

        mockMvc.perform(post("/api/maintenance/schedules/" + scheduleId + "/inspections")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"result\":\"PASS\",\"notes\":\"Leak repaired and retested\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.result").value("PASS"));

        mockMvc.perform(get("/api/maintenance/machines/qr/" + qrPayload).session(technician))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inspections", org.hamcrest.Matchers.hasSize(2)))
                .andExpect(jsonPath("$.inspections[*].result").value(org.hamcrest.Matchers.hasItems("PASS", "FAIL")))
                .andExpect(jsonPath("$.schedules[0].nextDueDate").value(org.hamcrest.Matchers.not("2026-12-26")));
    }


    @Test
    @Transactional
    void productionAvailabilityRequiresPassForTheSameFailedScheduleAndBlocksInactiveMachines() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "SAFE-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult created = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "Safety test machine")))
                .andExpect(status().isCreated()).andReturn();
        String machineId = responseString(created, "id");

        MvcResult firstSchedule = mockMvc.perform(post("/api/maintenance/machines/" + machineId + "/schedules")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Guard inspection\",\"intervalDays\":30,\"nextDueDate\":\"2026-12-26\"}"))
                .andExpect(status().isCreated()).andReturn();
        String failedScheduleId = responseString(firstSchedule, "id");
        MvcResult secondSchedule = mockMvc.perform(post("/api/maintenance/machines/" + machineId + "/schedules")
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Lubrication inspection\",\"intervalDays\":14,\"nextDueDate\":\"2026-12-26\"}"))
                .andExpect(status().isCreated()).andReturn();
        String otherScheduleId = responseString(secondSchedule, "id");

        MockHttpSession technician = session("MAINTENANCE_TECHNICIAN");
        mockMvc.perform(post("/api/maintenance/schedules/" + failedScheduleId + "/inspections")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"result\":\"FAIL\",\"notes\":\"Guard switch failed\"}"))
                .andExpect(status().isCreated());
        mockMvc.perform(post("/api/maintenance/schedules/" + otherScheduleId + "/inspections")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"result\":\"PASS\",\"notes\":\"Lubrication normal\"}"))
                .andExpect(status().isCreated());

        var failed = machineAvailability.findBlockingCondition(code).orElseThrow();
        org.junit.jupiter.api.Assertions.assertEquals("PREVENTIVE_INSPECTION_FAILED", failed.conditionType());

        mockMvc.perform(post("/api/maintenance/schedules/" + failedScheduleId + "/inspections")
                        .session(technician).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"result\":\"PASS\",\"notes\":\"Guard switch replaced and passed\"}"))
                .andExpect(status().isCreated());
        org.junit.jupiter.api.Assertions.assertTrue(machineAvailability.findBlockingCondition(code).isEmpty());
        org.junit.jupiter.api.Assertions.assertTrue(machineAvailability.findBlockingCondition("UNREGISTERED-" + code).isEmpty());

        mockMvc.perform(post("/api/maintenance/breakdowns").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"machineId\":\"" + machineId + "\",\"problemDescription\":\"Drive motor overheating\"}"))
                .andExpect(status().isOk());
        var openBreakdown = machineAvailability.findBlockingCondition(code).orElseThrow();
        org.junit.jupiter.api.Assertions.assertEquals("OPEN_BREAKDOWN", openBreakdown.conditionType());

        mockMvc.perform(put("/api/masters/machines/" + machineId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Safety test machine\",\"machineType\":\"PRODUCTION\",\"active\":false}"))
                .andExpect(status().isOk());
        var inactive = machineAvailability.findBlockingCondition(code).orElseThrow();
        org.junit.jupiter.api.Assertions.assertEquals("MACHINE_INACTIVE", inactive.conditionType());
    }

    @Test
    void registeredBreakdownsLinkByMachineIdAndLegacyTextHistoryRemainsVisible() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String code = "HIST-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MvcResult created = mockMvc.perform(post("/api/masters/machines").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(machineJson(code, "History machine")))
                .andExpect(status().isCreated()).andReturn();
        String machineId = responseString(created, "id");
        String qrPayload = responseString(created, "qrPayload");

        mockMvc.perform(post("/api/maintenance/breakdowns").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"machineId\":\"" + machineId + "\",\"problemDescription\":\"Registered breakdown\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.machineId").value(machineId))
                .andExpect(jsonPath("$.machineReference").value(code.toUpperCase()));

        mockMvc.perform(post("/api/maintenance/breakdowns").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"machineReference\":\"" + code + "\",\"problemDescription\":\"Legacy breakdown\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.machineId").value(org.hamcrest.Matchers.nullValue()));

        mockMvc.perform(get("/api/maintenance/machines/qr/" + qrPayload).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.breakdownHistory", org.hamcrest.Matchers.hasSize(2)));
    }


    private String machineJson(String code, String name) {
        return "{\"machineCode\":\"" + code + "\",\"name\":\"" + name
                + "\",\"machineType\":\"PRODUCTION\",\"manufacturer\":\"Factory OEM\","
                + "\"modelNumber\":\"MODEL-1\",\"serialNumber\":\"SN-" + UUID.randomUUID()
                + "\",\"specificationNotes\":\"Test fixture\",\"locationDescription\":\"Production hall\"}";
    }

    private String responseString(MvcResult result, String key) throws Exception {
        var node = tools.jackson.databind.json.JsonMapper.builder().build()
                .readTree(result.getResponse().getContentAsString());
        return node.get(key).asText();
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String username = "machine-" + roleCode.toLowerCase() + "-"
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
