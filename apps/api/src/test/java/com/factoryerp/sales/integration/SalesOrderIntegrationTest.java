package com.factoryerp.sales.integration;

import com.factoryerp.security.Role;
import com.factoryerp.security.RoleRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.production.service.ProductionService;
import com.factoryerp.warehouse.service.WarehouseService;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeAll;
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
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Sales Order and Box Specification API checks run only on disposable PostgreSQL CI. */
@EnabledIfEnvironmentVariable(named = "ERP_MIGRATION_TEST_DB_URL", matches = ".+")
@SpringBootTest
@AutoConfigureMockMvc
class SalesOrderIntegrationTest {
    private static final String PASSWORD = "Sales-Order-Integration-Password-25!";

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
    @Autowired private JdbcTemplate jdbc;
    @Autowired private ProductionService production;
    @Autowired private WarehouseService warehouse;

    @Test
    void adminCanCreateSpecificationOrderAndAppendAmendmentHistory() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);

        MvcResult customerResult = mockMvc.perform(post("/api/sales/customers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Order Customer %s","category":"PARAS"}
                                """.formatted(suffix)))
                .andExpect(status().isOk())
                .andReturn();
        String customerId = stringValue(customerResult.getResponse().getContentAsString(), "id");

        String unitId = ensureBoxUnit(admin);

        MvcResult specificationResult = mockMvc.perform(post("/api/sales/box-specifications").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"specificationCode":"SPEC-%s","name":"Sales integration specification",
                                 "attributes":{},"changeReason":"Sales integration fixture"}
                                """.formatted(suffix)))
                .andExpect(status().isOk()).andReturn();
        String specificationVersionId = stringValue(specificationResult.getResponse().getContentAsString(), "latestVersionId");
        MvcResult orderResult = mockMvc.perform(post("/api/sales/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "salesOrderNumber":"SO-%s",
                                  "customerId":"%s",
                                  "salesGroup":"PARAS",
                                  "boxSpecificationVersionId":"%s",
                                  "quantity":1200,
                                  "quantityUnitId":"%s",
                                  "dueDate":"2027-01-10",
                                  "notes":"Initial test order"
                                }
                                """.formatted(suffix, customerId, specificationVersionId, unitId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("DRAFT"))
                .andExpect(jsonPath("$.revisionNumber").value(1))
                .andReturn();
        String orderId = stringValue(orderResult.getResponse().getContentAsString(), "id");

        mockMvc.perform(put("/api/sales/orders/{id}", orderId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "quantity":1500,
                                  "changeReason":"Customer-approved quantity amendment",
                                  "version":0
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.quantity").value(1500))
                .andExpect(jsonPath("$.revisionNumber").value(2))
                .andExpect(jsonPath("$.version").value(1));

        mockMvc.perform(get("/api/sales/orders/{id}/versions", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].versionNumber").value(2))
                .andExpect(jsonPath("$[1].versionNumber").value(1))
                .andExpect(jsonPath("$[1].snapshot.quantity").value(1200));

        mockMvc.perform(post("/api/sales/orders/{id}/confirm", orderId).session(admin).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        MvcResult firstRequestResult = mockMvc.perform(post("/api/sales/orders/{id}/dispatch-requests", orderId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"plannedShipmentQuantity":700}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ASSIGNED"))
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(700))
                .andReturn();
        String firstRequestId = stringValue(firstRequestResult.getResponse().getContentAsString(), "id");
        String firstRequestReference = stringValue(firstRequestResult.getResponse().getContentAsString(), "requestReference");

        MvcResult secondRequestResult = mockMvc.perform(post("/api/sales/orders/{id}/dispatch-requests", orderId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"plannedShipmentQuantity":800}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ASSIGNED"))
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(800))
                .andReturn();
        String secondRequestId = stringValue(secondRequestResult.getResponse().getContentAsString(), "id");

        mockMvc.perform(post("/api/sales/orders/{id}/dispatch-requests", orderId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"plannedShipmentQuantity":1}
                                """))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-confirmation",
                        orderId, firstRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"outcome":"DELIVERED","deliveredQuantity":700,
                                 "customerConfirmer":"Customer receiver","evidenceReference":"REVISED-DELIVERY"}
                                """))
                .andExpect(status().isConflict());

        mockMvc.perform(get("/api/sales/orders/{id}/dispatch-requests", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));

        mockMvc.perform(get("/api/dispatch/shipments/sales-requests").session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", org.hamcrest.Matchers.hasItems(firstRequestId, secondRequestId)));

        mockMvc.perform(post("/api/dispatch/shipments/from-sales-request/{requestId}", firstRequestId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"approvalReason":"Admin approved this shipment-specific partial dispatch"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.salesDispatchRequestReference").value(firstRequestReference))
                .andExpect(jsonPath("$.salesOrderReference").value("SO-" + suffix))
                .andExpect(jsonPath("$.orderQuantity").value(1500))
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(700))
                .andExpect(jsonPath("$.quantityApproval.authority").value("ADMIN"));

        mockMvc.perform(get("/api/sales/orders/{id}/dispatch-requests", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].status").value("DISPATCH_CREATED"));

        MvcResult firstShipmentResult = mockMvc.perform(get("/api/dispatch/shipments").session(admin))
                .andExpect(status().isOk()).andReturn();
        String firstShipmentId = stringValue(firstShipmentResult.getResponse().getContentAsString(), "id");

        MvcResult secondShipmentResult = mockMvc.perform(post("/api/dispatch/shipments/from-sales-request/{requestId}", secondRequestId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"approvalReason":"Admin approved the second shipment-specific partial dispatch"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(800))
                .andReturn();
        String secondShipmentId = stringValue(secondShipmentResult.getResponse().getContentAsString(), "id");

        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-confirmation",
                        orderId, firstRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"outcome":"DELIVERED","deliveredQuantity":700,
                                 "customerConfirmer":"Customer receiver","evidenceReference":"CUSTOMER-DELIVERY-1"}
                                """))
                .andExpect(status().isConflict());

        jdbc.update("""
                UPDATE dispatch_shipments
                SET status = 'DISPATCH_COMPLETED', actual_loaded_quantity = ?,
                    factory_exit_at = CURRENT_TIMESTAMP
                WHERE id = ?
                """, 700, UUID.fromString(firstShipmentId));
        jdbc.update("""
                UPDATE dispatch_shipments
                SET status = 'DISPATCH_COMPLETED', actual_loaded_quantity = ?,
                    factory_exit_at = CURRENT_TIMESTAMP
                WHERE id = ?
                """, 800, UUID.fromString(secondShipmentId));

        mockMvc.perform(put("/api/dispatch/shipments/{id}/transporter-delivery-status", firstShipmentId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"status":"DELIVERY_REPORTED","evidenceReference":"TRANSPORTER-1","notes":"Transporter reports delivered"}
                                """))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/sales/orders/{id}", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-confirmation",
                        orderId, firstRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"outcome":"DELIVERED","deliveredQuantity":700,
                                 "customerConfirmer":"Customer receiver","evidenceReference":"CUSTOMER-DELIVERY-1"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("DELIVERED"));

        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-confirmation",
                        orderId, secondRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"outcome":"PARTIAL_DELIVERY","deliveredQuantity":750,
                                 "customerConfirmer":"Customer receiver","evidenceReference":"CUSTOMER-DELIVERY-2",
                                 "customerFindings":"Customer confirms 750; 50 units short"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("PARTIAL_DELIVERY"));

        mockMvc.perform(get("/api/sales/orders/{id}", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-resolution",
                        orderId, secondRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"disposition":"REDELIVERY_REQUIRED","accountedQuantity":0,
                                 "reason":"Admin reviewed the customer and transporter evidence; the 50-unit shortfall requires redelivery"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.resolution.disposition").value("REDELIVERY_REQUIRED"));

        MvcResult followUpRequestResult = mockMvc.perform(post("/api/sales/orders/{id}/dispatch-requests", orderId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"plannedShipmentQuantity":50}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(50))
                .andReturn();
        String followUpRequestId = stringValue(
                followUpRequestResult.getResponse().getContentAsString(), "id");

        MvcResult followUpShipmentResult = mockMvc.perform(post(
                        "/api/dispatch/shipments/from-sales-request/{requestId}", followUpRequestId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"approvalReason":"Admin approved redelivery of the remaining 50 units"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.plannedShipmentQuantity").value(50))
                .andReturn();
        String followUpShipmentId = stringValue(
                followUpShipmentResult.getResponse().getContentAsString(), "id");
        jdbc.update("""
                UPDATE dispatch_shipments
                SET status = 'DISPATCH_COMPLETED', actual_loaded_quantity = ?,
                    factory_exit_at = CURRENT_TIMESTAMP
                WHERE id = ?
                """, 50, UUID.fromString(followUpShipmentId));

        mockMvc.perform(post("/api/sales/orders/{orderId}/dispatch-requests/{requestId}/delivery-confirmation",
                        orderId, followUpRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"outcome":"DELIVERED","deliveredQuantity":50,
                                 "customerConfirmer":"Customer receiver","evidenceReference":"CUSTOMER-DELIVERY-3"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("DELIVERED"));

        mockMvc.perform(get("/api/sales/orders/{id}", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CLOSED"));

        MvcResult returnResult = mockMvc.perform(post(
                        "/api/sales/orders/{orderId}/dispatch-requests/{requestId}/customer-returns",
                        orderId, firstRequestId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"requestedQuantity":1,"customerFindings":"Customer returned one damaged box",
                                 "evidenceReference":"RETURN-PHOTO-1"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("REPORTED"))
                .andExpect(jsonPath("$.receivedBoxCount").value(0))
                .andReturn();
        String customerReturnId = stringValue(returnResult.getResponse().getContentAsString(), "id");

        mockMvc.perform(get("/api/sales/orders/{id}", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("DRAFT"));

        mockMvc.perform(post("/api/sales/orders/{id}/dispatch-requests", orderId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"plannedShipmentQuantity":1}
                                """))
                .andExpect(status().isConflict());

        mockMvc.perform(get("/api/sales/orders/{orderId}/customer-returns", orderId).session(admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(customerReturnId))
                .andExpect(jsonPath("$[0].status").value("REPORTED"));
    }

    @Test
    void cancellationAfterProductionStartsPausesJobPendingProductionManagerDecision() throws Exception {
        MockHttpSession admin = session("ADMIN");
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);

        MvcResult customerResult = mockMvc.perform(post("/api/sales/customers").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Cancellation Customer %s","category":"PARAS"}
                                """.formatted(suffix)))
                .andExpect(status().isOk()).andReturn();
        String customerId = stringValue(customerResult.getResponse().getContentAsString(), "id");

        MvcResult unitResult = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"code":"CU%s","name":"Cancellation Unit","decimalPlaces":0}
                                """.formatted(suffix)))
                .andExpect(status().isCreated()).andReturn();
        String unitId = stringValue(unitResult.getResponse().getContentAsString(), "id");

        String boxUnitId = ensureBoxUnit(admin);
        String finishedGoodCode = "CANCEL-FG-" + suffix;
        String rawMaterialCode = "CANCEL-RM-" + suffix;
        String finishedGoodItemId = createItem(admin, finishedGoodCode, "Cancellation finished good",
                boxUnitId, "FINISHED_GOOD");
        String rawMaterialItemId = createItem(admin, rawMaterialCode, "Cancellation raw material",
                unitId, "RAW_MATERIAL");
        String rawUnitCode = jdbc.queryForObject(
                "SELECT code FROM units_of_measure WHERE id = ?", String.class, UUID.fromString(unitId));

        MvcResult specificationResult = mockMvc.perform(post("/api/sales/box-specifications").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"specificationCode":"CANCEL-%s","name":"Cancellation test specification",
                                 "attributes":{},"changeReason":"Cancellation integration fixture"}
                                """.formatted(suffix)))
                .andExpect(status().isOk()).andReturn();
        String specificationId = stringValue(specificationResult.getResponse().getContentAsString(), "id");
        MvcResult mappingResult = mockMvc.perform(post("/api/sales/box-specifications/{id}/production-mapping", specificationId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"finishedGoodItemId":"%s","billOfMaterials":[
                                  {"rawMaterialItemId":"%s","quantityPerFinishedBox":1,"unitCode":"%s"}],
                                 "changeReason":"Cancellation integration fixture"}
                                """.formatted(finishedGoodItemId, rawMaterialItemId, rawUnitCode)))
                .andExpect(status().isOk()).andReturn();
        String specificationVersionId = stringValue(mappingResult.getResponse().getContentAsString(), "versionId");

        MvcResult orderResult = mockMvc.perform(post("/api/sales/orders").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"salesOrderNumber":"CANCEL-SO-%s","customerId":"%s","salesGroup":"PARAS",
                                 "boxSpecificationVersionId":"%s","quantity":100,"quantityUnitId":"%s",
                                 "dueDate":"2027-01-15","notes":"Cancellation hold test"}
                                """.formatted(suffix, customerId, specificationVersionId, boxUnitId)))
                .andExpect(status().isOk()).andReturn();
        String orderId = stringValue(orderResult.getResponse().getContentAsString(), "id");
        mockMvc.perform(post("/api/sales/orders/{id}/confirm", orderId).session(admin).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        MvcResult jobResult = mockMvc.perform(post("/api/production/job-cards").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"jobCardNumber":"CANCEL-JOB-%s","salesOrderId":"%s","plannedQuantity":100}
                                """.formatted(suffix, orderId)))
                .andExpect(status().isCreated()).andReturn();
        String jobId = stringValue(jobResult.getResponse().getContentAsString(), "id");
        issueCancellationBomMaterials(UUID.fromString(jobId), sessionAccountId(admin));
        production.confirmMaterialReady(UUID.fromString(jobId), sessionAccountId(admin));

        mockMvc.perform(post("/api/production/job-cards/{id}/stage-runs", jobId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"stage":"CORRUGATION","operationDate":"2026-12-26",
                                 "inputQuantity":10,"outputQuantity":9,"wastageQuantity":1,"unit":"CU%s","machineReference":"LEGACY-CORRUGATOR-%s"}
                                """.formatted(suffix, suffix)))
                .andExpect(status().isCreated());

        MvcResult cancellationResult = mockMvc.perform(post("/api/sales/orders/{id}/cancel", orderId).session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"reason":"Customer cancelled after Production had started"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.orderStatus").value("CANCELLED"))
                .andExpect(jsonPath("$.jobCardsHeld").value(1))
                .andExpect(jsonPath("$.dispositionStatus").value("PENDING_PRODUCTION_MANAGER_DECISION"))
                .andReturn();
        String cancellationId = stringValue(cancellationResult.getResponse().getContentAsString(), "cancellationId");

        assertEquals("IN_PROGRESS", jdbc.queryForObject(
                "SELECT status FROM production_job_cards WHERE id = ?", String.class, UUID.fromString(jobId)));
        assertNotNull(jdbc.queryForObject(
                "SELECT cancellation_hold_id FROM production_job_cards WHERE id = ?", UUID.class, UUID.fromString(jobId)));
        assertNotNull(jdbc.queryForObject(
                "SELECT cancellation_hold_id FROM production_corrugated_wip WHERE job_card_id = ?", UUID.class, UUID.fromString(jobId)));
        assertEquals("CANCELLED", jdbc.queryForObject(
                "SELECT status FROM sales_orders WHERE id = ?", String.class, UUID.fromString(orderId)));
        assertEquals(1L, jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_order_cancellations WHERE sales_order_id = ?",
                Long.class, UUID.fromString(orderId)));

        mockMvc.perform(post("/api/production/job-cards/{id}/corrugated-wip/receive", jobId)
                        .session(admin).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"quantity":1,"unit":"CU%s","palletReference":"CANCEL-HOLD",
                                 "reason":"Must be blocked after cancellation"}
                                """.formatted(suffix)))
                .andExpect(status().isConflict());
        assertEquals(0L, jdbc.queryForObject(
                "SELECT COUNT(*) FROM production_corrugated_wip_movements WHERE job_card_id = ?",
                Long.class, UUID.fromString(jobId)));

        MockHttpSession productionManager = session("PRODUCTION_MANAGER");
        mockMvc.perform(post("/api/production/sales-order-cancellations/{cancellationId}/decision", cancellationId)
                        .session(productionManager).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"decision":"STOP_AND_TRANSFER_TO_BUFFER",
                                 "decisionNote":"Stop the cancelled order and retain eligible material as buffer stock."}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.decision").value("STOP_AND_TRANSFER_TO_BUFFER"))
                .andExpect(jsonPath("$.stockDisposition").value("BUFFER_STOCK_DESIGNATED; FINISHED_GOODS_AVAILABLE_SUBJECT_TO_QUALITY; RAW_MATERIAL_RECONCILIATION_REQUIRED"));

        assertEquals("CANCELLED", jdbc.queryForObject(
                "SELECT status FROM production_job_cards WHERE id = ?", String.class, UUID.fromString(jobId)));
        assertEquals(true, jdbc.queryForObject(
                "SELECT buffer_stock FROM production_job_cards WHERE id = ?", Boolean.class, UUID.fromString(jobId)));
        assertEquals(true, jdbc.queryForObject(
                "SELECT buffer_stock FROM production_corrugated_wip WHERE job_card_id = ?", Boolean.class, UUID.fromString(jobId)));
        assertEquals(null, jdbc.queryForObject(
                "SELECT cancellation_hold_id FROM production_job_cards WHERE id = ?", UUID.class, UUID.fromString(jobId)));
    }

    @Test
    void employeeDoesNotInheritSalesOrderOrSpecificationPermissions() throws Exception {
        MockHttpSession employee = session("EMPLOYEE");

        mockMvc.perform(get("/api/sales/orders").session(employee))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/sales/box-specifications").session(employee))
                .andExpect(status().isForbidden());
    }

    private String ensureBoxUnit(MockHttpSession admin) throws Exception {
        List<String> existing = jdbc.queryForList(
                "SELECT id::text FROM units_of_measure WHERE code = 'BOX'", String.class);
        if (!existing.isEmpty()) return existing.getFirst();
        MvcResult result = mockMvc.perform(post("/api/masters/units").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"BOX\",\"name\":\"Box\",\"decimalPlaces\":0}"))
                .andExpect(status().isCreated()).andReturn();
        return stringValue(result.getResponse().getContentAsString(), "id");
    }

    private String createItem(MockHttpSession admin, String code, String name, String unitId,
                              String itemType) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/masters/items").session(admin).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"" + code + "\",\"name\":\"" + name + "\","
                                + "\"itemType\":\"" + itemType + "\",\"baseUnitId\":\"" + unitId + "\"}"))
                .andExpect(status().isCreated()).andReturn();
        return stringValue(result.getResponse().getContentAsString(), "id");
    }

    private MockHttpSession session(String roleCode) throws Exception {
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        Role role = roles.findByCode(roleCode).orElseThrow();
        UserAccount account = new UserAccount(null, role, "sales-order-" + roleCode.toLowerCase() + "-" + suffix,
                passwordEncoder.encode(PASSWORD));
        account.changePassword(passwordEncoder.encode(PASSWORD));
        accounts.saveAndFlush(account);

        MvcResult login = mockMvc.perform(post("/api/auth/login").with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"username":"%s","password":"%s"}
                                """.formatted(account.getUsername(), PASSWORD)))
                .andExpect(status().isOk())
                .andReturn();
        return (MockHttpSession) login.getRequest().getSession(false);
    }

    private static String stringValue(String json, String field) {
        Matcher matcher = Pattern.compile("\"" + Pattern.quote(field) + "\"\\s*:\\s*\"([^\"]+)\"")
                .matcher(json);
        if (!matcher.find()) throw new IllegalStateException("Missing JSON string field: " + field);
        return matcher.group(1);
    }
    private UUID sessionAccountId(MockHttpSession session) {
        return accounts.findByUsername((String) session.getAttribute("SPRING_SECURITY_CONTEXT"))
                .map(UserAccount::getId).orElseGet(() -> {
                    String username = jdbc.queryForObject(
                            "SELECT username FROM user_accounts WHERE id = (SELECT user_account_id FROM user_sessions WHERE session_id = ?)",
                            String.class, session.getId());
                    return accounts.findByUsername(username).orElseThrow().getId();
                });
    }

    private void issueCancellationBomMaterials(UUID jobCardId, UUID actorId) {
        List<java.util.Map<String, Object>> requirements = jdbc.queryForList("""
                SELECT (line ->> 'rawMaterialItemId')::uuid AS item_id,
                       ((line ->> 'quantityPerFinishedBox')::numeric * jc.planned_quantity) AS required_quantity,
                       line ->> 'unitCode' AS unit_code
                FROM production_job_cards jc
                JOIN sales_orders so ON so.id = jc.sales_order_id
                JOIN sales_box_specification_versions sv ON sv.id = so.box_specification_version_id
                CROSS JOIN LATERAL jsonb_array_elements(
                    COALESCE(sv.attributes -> 'billOfMaterials', '[]'::jsonb)
                ) AS line
                WHERE jc.id = ?
                """, jobCardId);
        if (requirements.isEmpty()) throw new IllegalStateException("Cancellation fixture Job Card has no BOM.");
        for (var requirement : requirements) {
            UUID itemId = (UUID) requirement.get("item_id");
            BigDecimal quantity = (BigDecimal) requirement.get("required_quantity");
            UUID unitId = jdbc.queryForObject("SELECT id FROM units_of_measure WHERE code = ?",
                    UUID.class, requirement.get("unit_code"));
            UUID locationId = UUID.randomUUID();
            UUID inwardId = UUID.randomUUID();
            UUID reelId = UUID.randomUUID();
            String token = UUID.randomUUID().toString().replace("-", "").substring(0, 12);
            jdbc.update("""
                    INSERT INTO storage_locations (id, code, name, location_type, active)
                    VALUES (?, ?, 'Cancellation integration stock', 'RAW_MATERIAL', TRUE)
                    """, locationId, "CANCEL-IT-" + token);
            jdbc.update("""
                    INSERT INTO warehouse_inwards
                        (id, goods_receipt_id, goods_receipt_line_id, item_id,
                         source_quantity, source_unit_id, checked_quantity, checked_unit_id,
                         location_id, status, recorded_by)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACCEPTED', ?)
                    """, inwardId, UUID.randomUUID(), UUID.randomUUID(), itemId,
                    quantity, unitId, quantity, unitId, locationId, actorId);
            jdbc.update("""
                    INSERT INTO warehouse_stock_reels (id, inward_id, item_id, reel_label, initial_quantity)
                    VALUES (?, ?, ?, ?, ?)
                    """, reelId, inwardId, itemId, "CANCEL-REEL-" + token, quantity);
            jdbc.update("""
                    INSERT INTO warehouse_stock_movements
                        (id, item_id, reel_id, movement_type, quantity, destination_location_id,
                         idempotency_key, reason, actor_account_id)
                    VALUES (?, ?, ?, 'INWARD', ?, ?, ?, 'Cancellation test accepted inward', ?)
                    """, UUID.randomUUID(), itemId, reelId, quantity, locationId, "cancel-inward-" + token, actorId);
            warehouse.issueMaterialToJobCard(new WarehouseService.MaterialIssueRequest(
                    jobCardId, reelId, locationId, quantity, "cancel-issue-" + token,
                    "Cancellation integration BOM issue", null), actorId);
        }
    }

}
