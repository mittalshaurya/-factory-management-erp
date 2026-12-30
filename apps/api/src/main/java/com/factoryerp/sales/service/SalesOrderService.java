package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.production.ProductionSalesOrderChangePort;
import com.factoryerp.integration.dispatch.DispatchDeliveryLookup;
import com.factoryerp.integration.warehouse.WarehouseCustomerReturnPort;
import com.factoryerp.integration.dispatch.DispatchSalesRequestCancellationPort;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.sales.domain.CustomerCategory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.JacksonException;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class SalesOrderService {
    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<>() {};

    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final JsonMapper json;
    private final ProductionSalesOrderChangePort productionChanges;
    private final DispatchSalesRequestCancellationPort dispatchCancellations;
    private final DispatchDeliveryLookup dispatchDeliveryLookup;
    private final WarehouseCustomerReturnPort warehouseCustomerReturns;

    public SalesOrderService(JdbcTemplate jdbc, AuditService audit, JsonMapper json,
                             ProductionSalesOrderChangePort productionChanges,
                             DispatchSalesRequestCancellationPort dispatchCancellations,
                             DispatchDeliveryLookup dispatchDeliveryLookup,
                             WarehouseCustomerReturnPort warehouseCustomerReturns) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.json = json;
        this.productionChanges = productionChanges;
        this.dispatchCancellations = dispatchCancellations;
        this.dispatchDeliveryLookup = dispatchDeliveryLookup;
        this.warehouseCustomerReturns = warehouseCustomerReturns;
    }

    @Transactional(readOnly = true)
    public List<BoxSpecificationView> listSpecifications(Boolean active, String query) {
        StringBuilder sql = new StringBuilder("""
                SELECT s.id, s.specification_code, s.name, s.active, s.created_at, s.updated_at, s.version,
                       v.id AS latest_version_id, v.version_number AS latest_version_number,
                       v.attributes AS latest_attributes
                FROM sales_box_specifications s
                LEFT JOIN LATERAL (
                    SELECT id, version_number, attributes
                    FROM sales_box_specification_versions
                    WHERE specification_id = s.id
                    ORDER BY version_number DESC
                    LIMIT 1
                ) v ON TRUE
                WHERE 1 = 1
                """);
        List<Object> args = new ArrayList<>();
        if (active != null) {
            sql.append(" AND s.active = ?");
            args.add(active);
        }
        if (query != null && !query.isBlank()) {
            sql.append(" AND (lower(s.name) LIKE lower(?) OR lower(s.specification_code) LIKE lower(?))");
            String pattern = "%" + query.trim() + "%";
            args.add(pattern);
            args.add(pattern);
        }
        sql.append(" ORDER BY lower(s.name), s.specification_code, s.id");
        return jdbc.query(sql.toString(), specificationRowMapper(), args.toArray());
    }

    @Transactional(readOnly = true)
    public BoxSpecificationView getSpecification(UUID id) {
        return jdbc.query("""
                SELECT s.id, s.specification_code, s.name, s.active, s.created_at, s.updated_at, s.version,
                       v.id AS latest_version_id, v.version_number AS latest_version_number,
                       v.attributes AS latest_attributes
                FROM sales_box_specifications s
                LEFT JOIN LATERAL (
                    SELECT id, version_number, attributes
                    FROM sales_box_specification_versions
                    WHERE specification_id = s.id
                    ORDER BY version_number DESC
                    LIMIT 1
                ) v ON TRUE
                WHERE s.id = ?
                """, specificationRowMapper(), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Box Specification not found."));
    }

    @Transactional(readOnly = true)
    public List<BoxSpecificationVersionView> specificationVersions(UUID id) {
        requireSpecificationExists(id);
        return jdbc.query("""
                SELECT id, specification_id, version_number, attributes, change_reason, created_by, created_at
                FROM sales_box_specification_versions
                WHERE specification_id = ?
                ORDER BY version_number DESC
                """, (rs, row) -> new BoxSpecificationVersionView(
                rs.getObject("id", UUID.class),
                rs.getObject("specification_id", UUID.class),
                rs.getInt("version_number"),
                readMap(rs.getString("attributes")),
                rs.getString("change_reason"),
                rs.getObject("created_by", UUID.class),
                rs.getTimestamp("created_at").toInstant()), id);
    }

    @Transactional
    public BoxSpecificationView createSpecification(
            String code, String name, Map<String, Object> attributes, String reason, UUID actorId) {
        String cleanCode = required(code, 64, "Specification code");
        String cleanName = required(name, 180, "Specification name");
        Map<String, Object> cleanAttributes = attributes == null ? Map.of() : new LinkedHashMap<>(attributes);
        if (cleanAttributes.containsKey("finishedGoodItemId") || cleanAttributes.containsKey("finishedGoodItemCode")
                || cleanAttributes.containsKey("billOfMaterials")) {
            throw new ConflictException("Finished Good mapping and BOM must be saved through the controlled Production Mapping action.");
        }
        String cleanReason = reason == null || reason.isBlank()
                ? "Initial specification creation" : required(reason, 500, "Change reason");
        UUID id = UUID.randomUUID();
        UUID versionId = UUID.randomUUID();
        try {
            jdbc.update("""
                    INSERT INTO sales_box_specifications
                        (id, specification_code, name, active, created_by, updated_by)
                    VALUES (?, ?, ?, TRUE, ?, ?)
                    """, id, cleanCode, cleanName, actorId, actorId);
            jdbc.update("""
                    INSERT INTO sales_box_specification_versions
                        (id, specification_id, version_number, attributes, change_reason, created_by)
                    VALUES (?, ?, 1, ?::jsonb, ?, ?)
                    """, versionId, id, writeJson(cleanAttributes), cleanReason, actorId);
        } catch (DuplicateKeyException ex) {
            throw new ConflictException("A Box Specification with this code already exists.");
        }
        audit.record(actorId, "SALES_BOX_SPECIFICATION_CREATED", "SALES_BOX_SPECIFICATION", id,
                cleanReason, null, specificationSnapshot(id, cleanCode, cleanName, true, 1, cleanAttributes));
        return getSpecification(id);
    }

    @Transactional
    public BoxSpecificationView addSpecificationVersion(
            UUID id, Map<String, Object> attributes, String reason, long expectedVersion, UUID actorId) {
        Map<String, Object> cleanAttributes = new LinkedHashMap<>(attributes == null ? Map.of() : attributes);
        String cleanReason = required(reason, 500, "Change reason");
        SpecificationMaster master = jdbc.query("""
                SELECT specification_code, name, active, version
                FROM sales_box_specifications
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new SpecificationMaster(
                rs.getString("specification_code"), rs.getString("name"),
                rs.getBoolean("active"), rs.getLong("version")), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Box Specification not found."));
        if (!master.active()) throw new ConflictException("An inactive Box Specification cannot receive a new version.");
        if (master.version() != expectedVersion) {
            throw new ConflictException("This Box Specification changed in another session. Refresh and retry.");
        }
        Map<String, Object> latestAttributes = jdbc.query("""
                SELECT attributes::text
                FROM sales_box_specification_versions
                WHERE specification_id = ?
                ORDER BY version_number DESC
                LIMIT 1
                FOR UPDATE
                """, (rs, row) -> readMap(rs.getString(1)), id).stream().findFirst().orElse(Map.of());
        for (String controlledKey : List.of("finishedGoodItemId", "finishedGoodItemCode", "billOfMaterials")) {
            Object existingValue = latestAttributes.get(controlledKey);
            if (existingValue != null) {
                Object suppliedValue = cleanAttributes.get(controlledKey);
                if (suppliedValue != null && !writeJson(Map.of("value", suppliedValue))
                        .equals(writeJson(Map.of("value", existingValue)))) {
                    throw new ConflictException("Finished Good mapping and BOM can only be changed through the controlled Production Mapping action.");
                }
                cleanAttributes.put(controlledKey, existingValue);
            } else if (cleanAttributes.containsKey(controlledKey)) {
                throw new ConflictException("Finished Good mapping and BOM must be saved through the controlled Production Mapping action.");
            }
        }
        int nextVersion = jdbc.queryForObject("""
                SELECT COALESCE(MAX(version_number), 0) + 1
                FROM sales_box_specification_versions
                WHERE specification_id = ?
                """, Integer.class, id);
        UUID versionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_box_specification_versions
                    (id, specification_id, version_number, attributes, change_reason, created_by)
                VALUES (?, ?, ?, ?::jsonb, ?, ?)
                """, versionId, id, nextVersion, writeJson(cleanAttributes), cleanReason, actorId);
        jdbc.update("""
                UPDATE sales_box_specifications
                SET updated_by = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ? AND version = ?
                """, actorId, id, expectedVersion);
        audit.record(actorId, "SALES_BOX_SPECIFICATION_VERSION_CREATED", "SALES_BOX_SPECIFICATION", id,
                cleanReason, Map.of("version", expectedVersion),
                specificationSnapshot(id, master.code(), master.name(), true, nextVersion, cleanAttributes));
        return getSpecification(id);
    }

    @Transactional(readOnly = true)
    public List<SalesOrderView> listOrders(CustomerCategory group, String status, UUID customerId) {
        StringBuilder sql = new StringBuilder("""
                SELECT id, sales_order_number, customer_id, sales_group, box_specification_version_id,
                       order_quantity, quantity_unit_id, due_date, status, notes, created_by, updated_by,
                       created_at, updated_at, revision_number, version
                FROM sales_orders
                WHERE 1 = 1
                """);
        List<Object> args = new ArrayList<>();
        if (group != null) { sql.append(" AND sales_group = ?"); args.add(group.name()); }
        if (status != null && !status.isBlank()) { sql.append(" AND status = ?"); args.add(status.trim().toUpperCase()); }
        if (customerId != null) { sql.append(" AND customer_id = ?"); args.add(customerId); }
        sql.append(" ORDER BY due_date, sales_order_number, id");
        return jdbc.query(sql.toString(), orderRowMapper(), args.toArray());
    }

    @Transactional(readOnly = true)
    public SalesOrderView getOrder(UUID id) {
        return jdbc.query("""
                SELECT id, sales_order_number, customer_id, sales_group, box_specification_version_id,
                       order_quantity, quantity_unit_id, due_date, status, notes, created_by, updated_by,
                       created_at, updated_at, revision_number, version
                FROM sales_orders WHERE id = ?
                """, orderRowMapper(), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
    }

    @Transactional(readOnly = true)
    public List<SalesOrderVersionView> orderVersions(UUID id) {
        getOrder(id);
        return jdbc.query("""
                SELECT id, sales_order_id, version_number, box_specification_version_id,
                       snapshot, change_reason, changed_by, changed_at
                FROM sales_order_versions
                WHERE sales_order_id = ?
                ORDER BY version_number DESC
                """, (rs, row) -> new SalesOrderVersionView(
                rs.getObject("id", UUID.class),
                rs.getObject("sales_order_id", UUID.class),
                rs.getInt("version_number"),
                rs.getObject("box_specification_version_id", UUID.class),
                readMap(rs.getString("snapshot")),
                rs.getString("change_reason"),
                rs.getObject("changed_by", UUID.class),
                rs.getTimestamp("changed_at").toInstant()), id);
    }

    @Transactional(readOnly = true)
    public List<SalesDispatchRequestView> dispatchRequests(UUID salesOrderId) {
        getOrder(salesOrderId);
        return jdbc.query("""
                SELECT id, request_reference, sales_order_id, sales_order_number_snapshot,
                       customer_reference, customer_name_snapshot, product_reference,
                       box_specification_version_id, quantity_unit_code, order_quantity,
                       planned_shipment_quantity, status, dispatch_shipment_id, dispatch_reference, cancellation_reference, cancellation_reason,
                       cancelled_at, cancelled_by, created_at, version
                FROM sales_dispatch_requests
                WHERE sales_order_id = ?
                ORDER BY created_at, id
                """, (rs, row) -> new SalesDispatchRequestView(
                rs.getObject("id", UUID.class), rs.getString("request_reference"),
                rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                rs.getString("customer_reference"), rs.getString("customer_name_snapshot"),
                rs.getString("product_reference"), rs.getObject("box_specification_version_id", UUID.class),
                rs.getString("quantity_unit_code"), rs.getBigDecimal("order_quantity"),
                rs.getBigDecimal("planned_shipment_quantity"), rs.getString("status"),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference"),
                rs.getString("cancellation_reference"), rs.getString("cancellation_reason"),
                rs.getTimestamp("cancelled_at") == null ? null : rs.getTimestamp("cancelled_at").toInstant(),
                rs.getObject("cancelled_by", UUID.class),
                rs.getTimestamp("created_at").toInstant(), rs.getLong("version")), salesOrderId);
    }

    @Transactional
    public SalesDeliveryConfirmationView confirmDelivery(UUID salesOrderId, UUID requestId,
            ConfirmDeliveryCommand command, UUID actorId) {
        OrderCurrent order = lockOrderForDelivery(salesOrderId);
        if ("CLOSED".equalsIgnoreCase(order.status()) || "CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A closed or cancelled Sales Order cannot accept another delivery confirmation.");
        }
        SalesDispatchRequestCurrent request = jdbc.query("""
                SELECT status, dispatch_shipment_id
                FROM sales_dispatch_requests
                WHERE id = ? AND sales_order_id = ?
                FOR UPDATE
                """, (rs, row) -> new SalesDispatchRequestCurrent(
                rs.getString("status"), rs.getObject("dispatch_shipment_id", UUID.class)),
                requestId, salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Dispatch Request not found."));
        if (!"DISPATCH_CREATED".equals(request.status()) || request.dispatchShipmentId() == null) {
            throw new ConflictException("Customer delivery can be confirmed only for a Dispatch-created shipment.");
        }
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_customer_returns
                WHERE sales_dispatch_request_id = ?
                """, Long.class, requestId) > 0) {
            throw new ConflictException("Delivery evidence cannot be revised after a customer return has been reported against this shipment.");
        }
        DispatchDeliveryLookup.DispatchDeliverySnapshot shipment = dispatchDeliveryLookup
                .findShipment(request.dispatchShipmentId())
                .orElseThrow(() -> new NotFoundException("Linked Dispatch shipment not found."));
        if (!"DISPATCH_COMPLETED".equals(shipment.status()) || shipment.factoryExitAt() == null
                || shipment.actualLoadedQuantity() == null || shipment.actualLoadedQuantity().signum() <= 0) {
            throw new ConflictException("Customer delivery confirmation is available only after Dispatch records factory exit and actual loaded quantity.");
        }

        String outcome = required(command.outcome(), 32, "Delivery outcome").toUpperCase(java.util.Locale.ROOT);
        if (!List.of("DELIVERED", "PARTIAL_DELIVERY", "DISCREPANCY_REPORTED",
                "FAILED", "REFUSED").contains(outcome)) {
            throw new IllegalArgumentException("Unsupported customer delivery outcome.");
        }
        BigDecimal delivered = command.deliveredQuantity();
        if (delivered == null || delivered.signum() < 0
                || delivered.compareTo(shipment.actualLoadedQuantity()) > 0) {
            throw new IllegalArgumentException("Delivered quantity must be between zero and the actual loaded quantity.");
        }
        String confirmer = required(command.customerConfirmer(), 160, "Customer confirmer");
        String evidence = cleanOptional(command.evidenceReference());
        String findings = cleanOptional(command.customerFindings());
        switch (outcome) {
            case "DELIVERED" -> {
                if (delivered.compareTo(shipment.actualLoadedQuantity()) != 0 || findings != null) {
                    throw new IllegalArgumentException("DELIVERED requires the full loaded quantity and no unresolved customer finding.");
                }
            }
            case "PARTIAL_DELIVERY" -> {
                if (delivered.signum() <= 0 || delivered.compareTo(shipment.actualLoadedQuantity()) >= 0 || findings == null) {
                    throw new IllegalArgumentException("PARTIAL_DELIVERY requires a short quantity and customer-side findings.");
                }
            }
            case "DISCREPANCY_REPORTED" -> {
                if (findings == null) throw new IllegalArgumentException("Customer-side findings are required for a delivery discrepancy.");
            }
            case "FAILED", "REFUSED" -> {
                if (delivered.signum() != 0 || findings == null) {
                    throw new IllegalArgumentException("FAILED or REFUSED requires zero delivered quantity and customer-side findings.");
                }
            }
            default -> throw new IllegalArgumentException("Unsupported customer delivery outcome.");
        }

        Integer revision = jdbc.queryForObject("""
                SELECT COALESCE(MAX(revision_number), 0) + 1
                FROM sales_dispatch_delivery_confirmations
                WHERE sales_dispatch_request_id = ?
                """, Integer.class, requestId);
        UUID confirmationId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_dispatch_delivery_confirmations
                    (id, sales_order_id, sales_dispatch_request_id, dispatch_shipment_id,
                     revision_number, outcome, delivered_quantity, customer_confirmer,
                     evidence_reference, customer_findings, recorded_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, confirmationId, salesOrderId, requestId, request.dispatchShipmentId(),
                revision, outcome, delivered, confirmer, evidence, findings, actorId);
        audit.record(actorId, "SALES_CUSTOMER_DELIVERY_OUTCOME_RECORDED", "SALES_DISPATCH_DELIVERY",
                confirmationId, findings,
                Map.of("dispatchShipmentId", request.dispatchShipmentId().toString()),
                Map.of("outcome", outcome, "deliveredQuantity", delivered.toPlainString(),
                        "customerConfirmer", confirmer,
                        "evidenceReference", evidence == null ? "" : evidence,
                        "customerFindings", findings == null ? "" : findings,
                        "revisionNumber", revision));
        closeOrderIfFulfilled(salesOrderId, actorId);
        return getDeliveryConfirmation(salesOrderId, requestId);
    }

    @Transactional
    public SalesDeliveryConfirmationView resolveDeliveryDiscrepancy(UUID salesOrderId, UUID requestId,
            DeliveryResolutionCommand command, UUID actorId, String actorRole) {
        if (!"ADMIN".equals(actorRole)) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Delivery discrepancy disposition currently requires an authenticated Admin.");
        }
        OrderCurrent order = lockOrderForDelivery(salesOrderId);
        if ("CLOSED".equalsIgnoreCase(order.status()) || "CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A closed or cancelled Sales Order cannot accept a delivery resolution.");
        }
        SalesDeliveryConfirmationCurrent confirmation = jdbc.query("""
                SELECT id, dispatch_shipment_id, outcome, delivered_quantity
                FROM sales_dispatch_delivery_confirmations
                WHERE sales_order_id = ? AND sales_dispatch_request_id = ?
                ORDER BY revision_number DESC
                LIMIT 1
                FOR UPDATE
                """, (rs, row) -> new SalesDeliveryConfirmationCurrent(
                rs.getObject("id", UUID.class), rs.getObject("dispatch_shipment_id", UUID.class),
                rs.getString("outcome"), rs.getBigDecimal("delivered_quantity")),
                salesOrderId, requestId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Customer delivery confirmation not found."));
        if (!List.of("PARTIAL_DELIVERY", "DISCREPANCY_REPORTED", "FAILED", "REFUSED")
                .contains(confirmation.outcome())) {
            throw new ConflictException("Admin disposition is available only for a failed, refused or reported delivery discrepancy.");
        }
        DispatchDeliveryLookup.DispatchDeliverySnapshot shipment = dispatchDeliveryLookup
                .findShipment(confirmation.dispatchShipmentId())
                .orElseThrow(() -> new NotFoundException("Linked Dispatch shipment not found."));
        if (!"DISPATCH_COMPLETED".equals(shipment.status()) || shipment.factoryExitAt() == null
                || shipment.actualLoadedQuantity() == null || shipment.actualLoadedQuantity().signum() <= 0) {
            throw new ConflictException("Discrepancy disposition requires the linked Dispatch shipment to remain factory-exit complete.");
        }
        BigDecimal shortfall = shipment.actualLoadedQuantity().subtract(confirmation.deliveredQuantity());
        BigDecimal accounted = command.accountedQuantity();
        if (accounted == null || accounted.signum() < 0 || accounted.compareTo(shortfall) > 0) {
            throw new IllegalArgumentException("Dispositioned quantity must be between zero and the unconfirmed loaded quantity.");
        }
        String disposition = required(command.disposition(), 120, "Discrepancy disposition");
        String reason = required(command.reason(), 1000, "Admin resolution reason");
        String evidence = cleanOptional(command.reviewedEvidenceReference());
        Integer revision = jdbc.queryForObject("""
                SELECT COALESCE(MAX(revision_number), 0) + 1
                FROM sales_dispatch_delivery_resolutions
                WHERE delivery_confirmation_id = ?
                """, Integer.class, confirmation.id());
        UUID resolutionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_dispatch_delivery_resolutions
                    (id, delivery_confirmation_id, revision_number, disposition,
                     accounted_quantity, reason, reviewed_evidence_reference, resolved_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """, resolutionId, confirmation.id(), revision, disposition, accounted, reason, evidence, actorId);
        audit.record(actorId, "SALES_DELIVERY_DISCREPANCY_RESOLVED", "SALES_DISPATCH_DELIVERY",
                confirmation.id(), reason,
                Map.of("outcome", confirmation.outcome(), "deliveredQuantity",
                        confirmation.deliveredQuantity().toPlainString()),
                Map.of("disposition", disposition, "accountedQuantity", accounted.toPlainString(),
                        "reviewedEvidenceReference", evidence == null ? "" : evidence,
                        "resolutionRevision", revision));
        closeOrderIfFulfilled(salesOrderId, actorId);
        return getDeliveryConfirmation(salesOrderId, requestId);
    }

    @Transactional(readOnly = true)
    public SalesDeliveryConfirmationView getDeliveryConfirmation(UUID salesOrderId, UUID requestId) {
        return jdbc.query("""
                SELECT c.id, c.sales_order_id, c.sales_dispatch_request_id, c.dispatch_shipment_id,
                       c.revision_number, c.outcome, c.delivered_quantity, c.customer_confirmer,
                       c.evidence_reference, c.customer_findings, c.recorded_by, c.confirmed_at,
                       r.id AS resolution_id, r.revision_number AS resolution_revision,
                       r.disposition, r.accounted_quantity, r.reason AS resolution_reason,
                       r.reviewed_evidence_reference, r.resolved_by, r.resolved_at
                FROM sales_dispatch_delivery_confirmations c
                LEFT JOIN LATERAL (
                    SELECT id, revision_number, disposition, accounted_quantity, reason,
                           reviewed_evidence_reference, resolved_by, resolved_at
                    FROM sales_dispatch_delivery_resolutions
                    WHERE delivery_confirmation_id = c.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) r ON TRUE
                WHERE c.sales_order_id = ? AND c.sales_dispatch_request_id = ?
                ORDER BY c.revision_number DESC
                LIMIT 1
                """, (rs, row) -> {
                    UUID resolutionId = rs.getObject("resolution_id", UUID.class);
                    SalesDeliveryResolutionView resolution = resolutionId == null ? null
                            : new SalesDeliveryResolutionView(resolutionId,
                                    rs.getInt("resolution_revision"), rs.getString("disposition"),
                                    rs.getBigDecimal("accounted_quantity"), rs.getString("resolution_reason"),
                                    rs.getString("reviewed_evidence_reference"),
                                    rs.getObject("resolved_by", UUID.class),
                                    rs.getTimestamp("resolved_at").toInstant());
                    return new SalesDeliveryConfirmationView(
                            rs.getObject("id", UUID.class), rs.getObject("sales_order_id", UUID.class),
                            rs.getObject("sales_dispatch_request_id", UUID.class),
                            rs.getObject("dispatch_shipment_id", UUID.class), rs.getInt("revision_number"),
                            rs.getString("outcome"), rs.getBigDecimal("delivered_quantity"),
                            rs.getString("customer_confirmer"), rs.getString("evidence_reference"),
                            rs.getString("customer_findings"), rs.getObject("recorded_by", UUID.class),
                            rs.getTimestamp("confirmed_at").toInstant(), resolution);
                }, salesOrderId, requestId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Customer delivery confirmation not found."));
    }

    private OrderCurrent lockOrderForDelivery(UUID salesOrderId) {
        return jdbc.query("""
                SELECT sales_order_number, customer_id, sales_group, box_specification_version_id,
                       order_quantity, quantity_unit_id, due_date, status, notes, revision_number, version
                FROM sales_orders
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new OrderCurrent(
                rs.getString("sales_order_number"), rs.getObject("customer_id", UUID.class),
                CustomerCategory.valueOf(rs.getString("sales_group")),
                rs.getObject("box_specification_version_id", UUID.class), rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class), rs.getObject("due_date", LocalDate.class),
                rs.getString("status"), rs.getString("notes"), rs.getInt("revision_number"), rs.getLong("version")),
                salesOrderId).stream().findFirst().orElseThrow(() -> new NotFoundException("Sales Order not found."));
    }

    private void closeOrderIfFulfilled(UUID salesOrderId, UUID actorId) {
        DeliveryClosureCheck check = jdbc.query("""
                SELECT so.order_quantity,
                       COUNT(dr.id) FILTER (WHERE dr.status = 'DISPATCH_CREATED') AS dispatched_count,
                       COUNT(dr.id) FILTER (WHERE dr.status = 'ASSIGNED') AS assigned_count,
                       COUNT(dr.id) FILTER (WHERE dr.status = 'DISPATCH_CREATED' AND c.id IS NULL) AS missing_confirmation_count,
                       COUNT(dr.id) FILTER (WHERE dr.status = 'DISPATCH_CREATED'
                           AND c.outcome = 'RETURN_REPORTED') AS blocked_outcome_count,
                       COUNT(dr.id) FILTER (WHERE dr.status = 'DISPATCH_CREATED'
                           AND c.outcome IN ('PARTIAL_DELIVERY','DISCREPANCY_REPORTED','FAILED','REFUSED')
                           AND r.id IS NULL) AS unresolved_count,
                       COALESCE(SUM(CASE WHEN dr.status = 'DISPATCH_CREATED'
                           THEN COALESCE(c.delivered_quantity, 0) + COALESCE(r.accounted_quantity, 0)
                                - COALESCE(ret.redelivery_quantity, 0) + COALESCE(ret.credit_quantity, 0)
                           ELSE 0 END), 0) AS accounted_quantity,
                       COALESCE(SUM(ret.open_return_count), 0) AS open_return_count
                FROM sales_orders so
                LEFT JOIN sales_dispatch_requests dr
                    ON dr.sales_order_id = so.id AND dr.status <> 'CANCELLED'
                LEFT JOIN LATERAL (
                    SELECT id, outcome, delivered_quantity
                    FROM sales_dispatch_delivery_confirmations
                    WHERE sales_dispatch_request_id = dr.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) c ON TRUE
                LEFT JOIN LATERAL (
                    SELECT id, accounted_quantity
                    FROM sales_dispatch_delivery_resolutions
                    WHERE delivery_confirmation_id = c.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) r ON TRUE
                LEFT JOIN LATERAL (
                    SELECT COUNT(*) FILTER (WHERE rr.id IS NULL) AS open_return_count,
                           COALESCE(SUM(CASE WHEN rr.id IS NOT NULL
                               THEN cr.requested_quantity ELSE 0 END), 0) AS redelivery_quantity,
                           COALESCE(SUM(CASE WHEN rr.disposition = 'CREDIT'
                               THEN rr.accounted_quantity ELSE 0 END), 0) AS credit_quantity
                    FROM sales_customer_returns cr
                    LEFT JOIN LATERAL (
                        SELECT id, disposition, accounted_quantity
                        FROM sales_customer_return_resolutions
                        WHERE sales_customer_return_id = cr.id
                        ORDER BY revision_number DESC
                        LIMIT 1
                    ) rr ON TRUE
                    WHERE cr.sales_dispatch_request_id = dr.id
                ) ret ON TRUE
                WHERE so.id = ?
                GROUP BY so.order_quantity
                """, (rs, row) -> new DeliveryClosureCheck(
                rs.getBigDecimal("order_quantity"), rs.getLong("dispatched_count"),
                rs.getLong("assigned_count"), rs.getLong("missing_confirmation_count"),
                rs.getLong("blocked_outcome_count"), rs.getLong("unresolved_count"),
                rs.getBigDecimal("accounted_quantity"), rs.getLong("open_return_count")), salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if (check.dispatchedCount() == 0 || check.assignedCount() > 0
                || check.missingConfirmationCount() > 0 || check.blockedOutcomeCount() > 0
                || check.unresolvedCount() > 0 || check.openReturnCount() > 0
                || check.accountedQuantity().compareTo(check.orderQuantity()) != 0) {
            return;
        }
        OrderCurrent current = lockOrderForDelivery(salesOrderId);
        if ("CLOSED".equalsIgnoreCase(current.status()) || "CANCELLED".equalsIgnoreCase(current.status())) return;
        int revision = current.revisionNumber() + 1;
        String reason = "Full required quantity accounted for; customer delivery confirmed and discrepancies dispositioned";
        Map<String, Object> snapshot = orderSnapshot(current.number(), current.customerId(), current.group(),
                current.specificationVersionId(), current.quantity(), current.unitId(), current.dueDate(),
                "CLOSED", current.notes(), revision);
        jdbc.update("""
                UPDATE sales_orders
                SET status = 'CLOSED', closed_at = CURRENT_TIMESTAMP, closed_by = ?,
                    updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                    revision_number = ?, version = version + 1
                WHERE id = ? AND version = ?
                """, actorId, actorId, revision, salesOrderId, current.version());
        UUID versionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_order_versions
                    (id, sales_order_id, version_number, box_specification_version_id,
                     snapshot, change_reason, changed_by)
                VALUES (?, ?, ?, ?, ?::jsonb, ?, ?)
                """, versionId, salesOrderId, revision, current.specificationVersionId(),
                writeJson(snapshot), reason, actorId);
        audit.record(actorId, "SALES_ORDER_CLOSED", "SALES_ORDER", salesOrderId, reason,
                orderSnapshot(current.number(), current.customerId(), current.group(),
                        current.specificationVersionId(), current.quantity(), current.unitId(),
                        current.dueDate(), current.status(), current.notes(), current.revisionNumber()),
                snapshot);
    }


    @Transactional
    public SalesCustomerReturnView reportCustomerReturn(UUID salesOrderId, UUID requestId,
            CustomerReturnCommand command, UUID actorId) {
        OrderCurrent order = lockOrderForDelivery(salesOrderId);
        if ("CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A cancelled Sales Order cannot accept a customer return.");
        }
        if ("CLOSED".equalsIgnoreCase(order.status())) reopenOrderForCustomerReturn(salesOrderId, order, actorId);
        SalesDispatchRequestCurrent request = jdbc.query("""
                SELECT status, dispatch_shipment_id
                FROM sales_dispatch_requests
                WHERE id = ? AND sales_order_id = ?
                FOR UPDATE
                """, (rs, row) -> new SalesDispatchRequestCurrent(
                rs.getString("status"), rs.getObject("dispatch_shipment_id", UUID.class)),
                requestId, salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Dispatch Request not found."));
        if (!"DISPATCH_CREATED".equals(request.status()) || request.dispatchShipmentId() == null) {
            throw new ConflictException("A customer return must reference a Dispatch-created shipment.");
        }
        SalesDeliveryConfirmationCurrent confirmation = jdbc.query("""
                SELECT id, dispatch_shipment_id, outcome, delivered_quantity
                FROM sales_dispatch_delivery_confirmations
                WHERE sales_order_id = ? AND sales_dispatch_request_id = ?
                ORDER BY revision_number DESC
                LIMIT 1
                FOR UPDATE
                """, (rs, row) -> new SalesDeliveryConfirmationCurrent(
                rs.getObject("id", UUID.class), rs.getObject("dispatch_shipment_id", UUID.class),
                rs.getString("outcome"), rs.getBigDecimal("delivered_quantity")),
                salesOrderId, requestId).stream().findFirst()
                .orElseThrow(() -> new ConflictException("Customer delivery must be confirmed before a return can be reported."));
        if (!request.dispatchShipmentId().equals(confirmation.dispatchShipmentId())
                || !List.of("DELIVERED", "PARTIAL_DELIVERY").contains(confirmation.outcome())) {
            throw new ConflictException("Only a delivered shipment can be reported as a customer return.");
        }
        DispatchDeliveryLookup.DispatchDeliverySnapshot shipment = dispatchDeliveryLookup
                .findShipment(request.dispatchShipmentId())
                .orElseThrow(() -> new NotFoundException("Linked Dispatch shipment not found."));
        if (!"DISPATCH_COMPLETED".equals(shipment.status()) || shipment.factoryExitAt() == null) {
            throw new ConflictException("The linked shipment must have a recorded factory exit.");
        }
        BigDecimal quantity = command.requestedQuantity();
        if (quantity == null || quantity.signum() <= 0
                || quantity.stripTrailingZeros().scale() > 0) {
            throw new IllegalArgumentException("Customer returns must be a positive whole number of individually identified boxes.");
        }
        BigDecimal previouslyReturned = jdbc.queryForObject("""
                SELECT COALESCE(SUM(requested_quantity), 0)
                FROM sales_customer_returns
                WHERE delivery_confirmation_id = ?
                """, BigDecimal.class, confirmation.id());
        BigDecimal returnable = confirmation.deliveredQuantity()
                .subtract(previouslyReturned == null ? BigDecimal.ZERO : previouslyReturned);
        if (quantity.compareTo(returnable) > 0) {
            throw new ConflictException("The reported return quantity exceeds the delivered quantity not already returned.");
        }
        String findings = required(command.customerFindings(), 1000, "Customer return findings");
        String evidence = cleanOptional(command.evidenceReference());
        UUID returnId = UUID.randomUUID();
        String reference = "RET-" + returnId;
        jdbc.update("""
                INSERT INTO sales_customer_returns
                    (id, return_reference, sales_order_id, sales_dispatch_request_id,
                     delivery_confirmation_id, dispatch_shipment_id, requested_quantity,
                     customer_findings, evidence_reference, reported_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, returnId, reference, salesOrderId, requestId, confirmation.id(),
                request.dispatchShipmentId(), quantity, findings, evidence, actorId);
        audit.record(actorId, "SALES_CUSTOMER_RETURN_REPORTED", "SALES_CUSTOMER_RETURN",
                returnId, findings, null,
                Map.of("returnReference", reference, "salesOrderId", salesOrderId.toString(),
                        "dispatchShipmentId", request.dispatchShipmentId().toString(),
                        "requestedQuantity", quantity.toPlainString(),
                        "evidenceReference", evidence == null ? "" : evidence));
        return getCustomerReturn(salesOrderId, returnId);
    }

    @Transactional(readOnly = true)
    public List<SalesCustomerReturnView> listCustomerReturns(UUID salesOrderId) {
        return customerReturnViews(salesOrderId, null);
    }

    @Transactional(readOnly = true)
    public SalesCustomerReturnView getCustomerReturn(UUID salesOrderId, UUID returnId) {
        return customerReturnViews(salesOrderId, returnId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales customer return was not found."));
    }

    @Transactional
    public SalesCustomerReturnView resolveCustomerReturn(UUID salesOrderId, UUID returnId,
            CustomerReturnResolutionCommand command, UUID actorId, String actorRole) {
        if (!"ADMIN".equals(actorRole)) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Customer return commercial disposition currently requires an authenticated Admin.");
        }
        OrderCurrent order = lockOrderForDelivery(salesOrderId);
        if ("CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A cancelled Sales Order cannot receive a customer return resolution.");
        }
        ReturnCurrent customerReturn = jdbc.query("""
                SELECT id, dispatch_shipment_id, requested_quantity
                FROM sales_customer_returns
                WHERE id = ? AND sales_order_id = ?
                FOR UPDATE
                """, (rs, row) -> new ReturnCurrent(rs.getObject("id", UUID.class),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getBigDecimal("requested_quantity")),
                returnId, salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales customer return was not found."));
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_customer_return_resolutions
                WHERE sales_customer_return_id = ?
                """, Long.class, returnId) > 0) {
            throw new ConflictException("This customer return already has a final Admin disposition.");
        }
        WarehouseCustomerReturnPort.ReturnReceiptSummary receiptSummary =
                warehouseCustomerReturns.getSummary(returnId);
        long received = receiptSummary.receivedBoxCount();
        long pending = receiptSummary.pendingQualityCount();
        long approved = receiptSummary.qualityApprovedCount();
        if (customerReturn.requestedQuantity().stripTrailingZeros().scale() > 0
                || received != customerReturn.requestedQuantity().longValueExact() || pending > 0) {
            throw new ConflictException("Warehouse must receive every reported box and Quality must finish every inspection before Admin can resolve the return.");
        }
        String disposition = required(command.disposition(), 24, "Customer return disposition").toUpperCase(java.util.Locale.ROOT);
        BigDecimal accounted = command.accountedQuantity();
        if ("CREDIT".equals(disposition)) {
            if (accounted == null || accounted.compareTo(customerReturn.requestedQuantity()) != 0) {
                throw new IllegalArgumentException("CREDIT must account for the full customer-return quantity.");
            }
        } else if ("REDELIVER".equals(disposition)) {
            if (accounted == null || accounted.signum() != 0 || approved != received) {
                throw new ConflictException("REDELIVER requires every returned box to pass Quality and zero quantity to be commercially accounted for.");
            }
        } else {
            throw new IllegalArgumentException("Customer return disposition must be CREDIT or REDELIVER.");
        }
        String reason = required(command.reason(), 1000, "Admin customer return resolution reason");
        String evidence = cleanOptional(command.reviewedEvidenceReference());
        UUID resolutionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_customer_return_resolutions
                    (id, sales_customer_return_id, revision_number, disposition,
                     accounted_quantity, reason, reviewed_evidence_reference, resolved_by)
                VALUES (?, ?, 1, ?, ?, ?, ?, ?)
                """, resolutionId, returnId, disposition, accounted, reason, evidence, actorId);
        audit.record(actorId, "SALES_CUSTOMER_RETURN_RESOLVED", "SALES_CUSTOMER_RETURN",
                returnId, reason, Map.of("requestedQuantity", customerReturn.requestedQuantity().toPlainString()),
                Map.of("disposition", disposition, "accountedQuantity", accounted.toPlainString(),
                        "reviewedEvidenceReference", evidence == null ? "" : evidence));
        UUID followUpRequestId = null;
        if ("REDELIVER".equals(disposition)) {
            SalesDispatchRequestView followUp = createDispatchRequest(
                    salesOrderId, customerReturn.requestedQuantity(), actorId, true);
            followUpRequestId = followUp.id();
            jdbc.update("""
                    INSERT INTO sales_customer_return_resolutions
                        (id, sales_customer_return_id, revision_number, disposition,
                         accounted_quantity, reason, reviewed_evidence_reference,
                         follow_up_dispatch_request_id, resolved_by)
                    VALUES (?, ?, 2, ?, ?, ?, ?, ?, ?)
                    """, UUID.randomUUID(), returnId, disposition, accounted, reason,
                    evidence, followUpRequestId, actorId);
            audit.record(actorId, "SALES_CUSTOMER_RETURN_REDELIVERY_REQUEST_CREATED",
                    "SALES_CUSTOMER_RETURN", returnId, reason, null,
                    Map.of("followUpDispatchRequestId", followUpRequestId.toString()));
        }
        closeOrderIfFulfilled(salesOrderId, actorId);
        return getCustomerReturn(salesOrderId, returnId);
    }

    private void reopenOrderForCustomerReturn(UUID salesOrderId, OrderCurrent current, UUID actorId) {
        int revision = current.revisionNumber() + 1;
        Map<String, Object> snapshot = orderSnapshot(current.number(), current.customerId(), current.group(),
                current.specificationVersionId(), current.quantity(), current.unitId(), current.dueDate(),
                "DRAFT", current.notes(), revision);
        jdbc.update("""
                UPDATE sales_orders
                SET status = 'DRAFT', closed_at = NULL, closed_by = NULL,
                    updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                    revision_number = ?, version = version + 1
                WHERE id = ? AND version = ?
                """, actorId, revision, salesOrderId, current.version());
        jdbc.update("""
                INSERT INTO sales_order_versions
                    (id, sales_order_id, version_number, box_specification_version_id,
                     snapshot, change_reason, changed_by)
                VALUES (?, ?, ?, ?, ?::jsonb, ?, ?)
                """, UUID.randomUUID(), salesOrderId, revision, current.specificationVersionId(),
                writeJson(snapshot), "Reopened for a reported customer return", actorId);
        audit.record(actorId, "SALES_ORDER_REOPENED_FOR_CUSTOMER_RETURN", "SALES_ORDER",
                salesOrderId, "Customer return reported after order closure",
                Map.of("status", "CLOSED"), snapshot);
    }

    private List<SalesCustomerReturnView> customerReturnViews(UUID salesOrderId, UUID returnId) {
        List<SalesCustomerReturnView> salesRows = jdbc.query("""
                SELECT cr.id, cr.return_reference, cr.sales_order_id, cr.sales_dispatch_request_id,
                       cr.dispatch_shipment_id, cr.requested_quantity, cr.customer_findings,
                       cr.evidence_reference, cr.reported_by, cr.reported_at,
                       resolution.id AS resolution_id, resolution.disposition,
                       resolution.accounted_quantity, resolution.reason AS resolution_reason,
                       resolution.reviewed_evidence_reference, resolution.follow_up_dispatch_request_id,
                       resolution.resolved_by, resolution.resolved_at
                FROM sales_customer_returns cr
                LEFT JOIN LATERAL (
                    SELECT id, disposition, accounted_quantity, reason, reviewed_evidence_reference,
                           follow_up_dispatch_request_id, resolved_by, resolved_at
                    FROM sales_customer_return_resolutions
                    WHERE sales_customer_return_id = cr.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) resolution ON TRUE
                WHERE cr.sales_order_id = ? AND (CAST(? AS UUID) IS NULL OR cr.id = ?)
                ORDER BY cr.reported_at DESC
                """, (rs, row) -> {
                    SalesCustomerReturnResolutionView resolution = rs.getObject("resolution_id", UUID.class) == null
                            ? null : new SalesCustomerReturnResolutionView(
                            rs.getObject("resolution_id", UUID.class), rs.getString("disposition"),
                            rs.getBigDecimal("accounted_quantity"), rs.getString("resolution_reason"),
                            rs.getString("reviewed_evidence_reference"),
                            rs.getObject("follow_up_dispatch_request_id", UUID.class),
                            rs.getObject("resolved_by", UUID.class), rs.getTimestamp("resolved_at").toInstant());
                    return new SalesCustomerReturnView(
                            rs.getObject("id", UUID.class), rs.getString("return_reference"),
                            rs.getObject("sales_order_id", UUID.class),
                            rs.getObject("sales_dispatch_request_id", UUID.class),
                            rs.getObject("dispatch_shipment_id", UUID.class),
                            rs.getBigDecimal("requested_quantity"), rs.getString("customer_findings"),
                            rs.getString("evidence_reference"), rs.getObject("reported_by", UUID.class),
                            rs.getTimestamp("reported_at").toInstant(), "REPORTED", 0, 0, 0, 0, resolution);
                }, salesOrderId, returnId, returnId);
        return salesRows.stream().map(value -> {
            WarehouseCustomerReturnPort.ReturnReceiptSummary summary =
                    warehouseCustomerReturns.getSummary(value.id());
            String status = value.resolution() != null ? "RESOLVED_" + value.resolution().disposition()
                    : summary.pendingQualityCount() > 0 ? "QUALITY_PENDING"
                    : summary.receivedBoxCount() == 0 ? "REPORTED"
                    : summary.receivedBoxCount() < value.requestedQuantity().longValue()
                        ? "PARTIALLY_RECEIVED" : "QUALITY_COMPLETE";
            return new SalesCustomerReturnView(value.id(), value.returnReference(), value.salesOrderId(),
                    value.salesDispatchRequestId(), value.dispatchShipmentId(), value.requestedQuantity(),
                    value.customerFindings(), value.evidenceReference(), value.reportedBy(), value.reportedAt(),
                    status, summary.receivedBoxCount(), summary.pendingQualityCount(),
                    summary.qualityApprovedCount(), summary.qualityRejectedCount(), value.resolution());
        }).toList();
    }

    @Transactional
    public SalesDispatchRequestView cancelDispatchRequest(UUID salesOrderId, UUID requestId,
            String cancellationReference, String reason, UUID actorId, String actorRole) {
        String reference = required(cancellationReference, 120, "Sales cancellation reference");
        String cancellationReason = required(reason, 500, "Sales cancellation reason");
        String status = jdbc.query("""
                SELECT status FROM sales_dispatch_requests
                WHERE id = ? AND sales_order_id = ?
                FOR UPDATE
                """, (rs, row) -> rs.getString("status"), requestId, salesOrderId)
                .stream().findFirst().orElseThrow(() -> new NotFoundException("Sales Dispatch Request not found."));
        if ("ASSIGNED".equals(status)) {
            int updated = jdbc.update("""
                    UPDATE sales_dispatch_requests
                    SET status = 'CANCELLED', cancellation_reference = ?, cancellation_reason = ?,
                        cancelled_at = CURRENT_TIMESTAMP, cancelled_by = ?,
                        updated_by = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                    WHERE id = ? AND sales_order_id = ? AND status = 'ASSIGNED'
                    """, reference, cancellationReason, actorId, actorId, requestId, salesOrderId);
            if (updated != 1) throw new ConflictException("Sales Dispatch Request changed while it was being cancelled.");
            audit.record(actorId, "SALES_DISPATCH_REQUEST_CANCELLED", "SALES_DISPATCH_REQUEST",
                    requestId, cancellationReason, Map.of("status", "ASSIGNED"),
                    Map.of("status", "CANCELLED", "cancellationReference", reference));
        } else if ("DISPATCH_CREATED".equals(status)) {
            dispatchCancellations.cancelShipmentForSalesRequest(
                    requestId, reference, cancellationReason, actorId, actorRole);
        } else {
            throw new ConflictException("Only an assigned or active Dispatch Request can be cancelled.");
        }
        return jdbc.query("""
                SELECT id, request_reference, sales_order_id, sales_order_number_snapshot,
                       customer_reference, customer_name_snapshot, product_reference,
                       box_specification_version_id, quantity_unit_code, order_quantity,
                       planned_shipment_quantity, status, dispatch_shipment_id, dispatch_reference, cancellation_reference, cancellation_reason,
                       cancelled_at, cancelled_by, created_at, version
                FROM sales_dispatch_requests WHERE id = ?
                """, (rs, row) -> new SalesDispatchRequestView(
                rs.getObject("id", UUID.class), rs.getString("request_reference"),
                rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                rs.getString("customer_reference"), rs.getString("customer_name_snapshot"),
                rs.getString("product_reference"), rs.getObject("box_specification_version_id", UUID.class),
                rs.getString("quantity_unit_code"), rs.getBigDecimal("order_quantity"),
                rs.getBigDecimal("planned_shipment_quantity"), rs.getString("status"),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference"),
                rs.getString("cancellation_reference"), rs.getString("cancellation_reason"),
                rs.getTimestamp("cancelled_at") == null ? null : rs.getTimestamp("cancelled_at").toInstant(),
                rs.getObject("cancelled_by", UUID.class),
                rs.getTimestamp("created_at").toInstant(), rs.getLong("version")), requestId)
                .stream().findFirst().orElseThrow();
    }

    @Transactional
    public SalesDispatchRequestView createDispatchRequest(UUID salesOrderId, BigDecimal plannedShipmentQuantity, UUID actorId) {
        return createDispatchRequest(salesOrderId, plannedShipmentQuantity, actorId, false);
    }

    private SalesDispatchRequestView createDispatchRequest(UUID salesOrderId, BigDecimal plannedShipmentQuantity, UUID actorId, boolean returnRedelivery) {
        if (plannedShipmentQuantity == null || plannedShipmentQuantity.signum() <= 0) {
            throw new IllegalArgumentException("Planned shipment quantity must be greater than zero.");
        }
        SalesDispatchOrderCurrent order = jdbc.query("""
                SELECT so.sales_order_number, so.customer_id, c.name AS customer_name,
                       so.box_specification_version_id, s.specification_code,
                       sv.version_number AS specification_version_number,
                       so.order_quantity, so.quantity_unit_id, u.code AS quantity_unit_code, so.status
                FROM sales_orders so
                JOIN sales_customers c ON c.id = so.customer_id
                JOIN sales_box_specification_versions sv ON sv.id = so.box_specification_version_id
                JOIN sales_box_specifications s ON s.id = sv.specification_id
                JOIN units_of_measure u ON u.id = so.quantity_unit_id
                WHERE so.id = ?
                FOR UPDATE OF so
                """, (rs, row) -> new SalesDispatchOrderCurrent(
                rs.getString("sales_order_number"),
                rs.getObject("customer_id", UUID.class),
                rs.getString("customer_name"),
                rs.getObject("box_specification_version_id", UUID.class),
                rs.getString("specification_code"),
                rs.getInt("specification_version_number"),
                rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class),
                rs.getString("quantity_unit_code"),
                rs.getString("status")), salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if ("CLOSED".equalsIgnoreCase(order.status()) || "CANCELLED".equalsIgnoreCase(order.status())) {
            throw new ConflictException("A closed or cancelled Sales Order cannot receive another Dispatch Request.");
        }
        if (!"CONFIRMED".equalsIgnoreCase(order.status()) && !(returnRedelivery && "DRAFT".equalsIgnoreCase(order.status()))) {
            throw new ConflictException("Confirm the Sales Order before creating a Dispatch Request.");
        }
        if (plannedShipmentQuantity.compareTo(order.orderQuantity()) > 0) {
            throw new ConflictException("A shipment request cannot exceed the Sales Order quantity.");
        }
        DeliveryCapacity capacity = jdbc.query("""
                SELECT COALESCE(SUM(CASE WHEN c.id IS NULL
                           THEN dr.planned_shipment_quantity
                           ELSE COALESCE(c.delivered_quantity, 0) + COALESCE(r.accounted_quantity, 0)
                                - COALESCE(ret.redelivery_quantity, 0) + COALESCE(ret.credit_quantity, 0)
                       END), 0) AS accounted_quantity,
                       COUNT(dr.id) FILTER (WHERE c.outcome = 'RETURN_REPORTED')
                           + COALESCE(SUM(ret.open_return_count), 0) AS return_reported_count,
                       COUNT(dr.id) FILTER (WHERE c.outcome IN (
                           'PARTIAL_DELIVERY','DISCREPANCY_REPORTED','FAILED','REFUSED'
                       ) AND r.id IS NULL) AS unresolved_count
                FROM sales_dispatch_requests dr
                LEFT JOIN LATERAL (
                    SELECT id, outcome, delivered_quantity
                    FROM sales_dispatch_delivery_confirmations
                    WHERE sales_dispatch_request_id = dr.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) c ON TRUE
                LEFT JOIN LATERAL (
                    SELECT id, accounted_quantity
                    FROM sales_dispatch_delivery_resolutions
                    WHERE delivery_confirmation_id = c.id
                    ORDER BY revision_number DESC
                    LIMIT 1
                ) r ON TRUE
                LEFT JOIN LATERAL (
                    SELECT COUNT(*) FILTER (WHERE rr.id IS NULL) AS open_return_count,
                           COALESCE(SUM(CASE WHEN rr.id IS NOT NULL
                               THEN cr.requested_quantity ELSE 0 END), 0) AS redelivery_quantity,
                           COALESCE(SUM(CASE WHEN rr.disposition = 'CREDIT'
                               THEN rr.accounted_quantity ELSE 0 END), 0) AS credit_quantity
                    FROM sales_customer_returns cr
                    LEFT JOIN LATERAL (
                        SELECT id, disposition, accounted_quantity
                        FROM sales_customer_return_resolutions
                        WHERE sales_customer_return_id = cr.id
                        ORDER BY revision_number DESC
                        LIMIT 1
                    ) rr ON TRUE
                    WHERE cr.sales_dispatch_request_id = dr.id
                ) ret ON TRUE
                WHERE dr.sales_order_id = ? AND dr.status <> 'CANCELLED'
                """, (rs, row) -> new DeliveryCapacity(
                rs.getBigDecimal("accounted_quantity"), rs.getLong("return_reported_count"),
                rs.getLong("unresolved_count")), salesOrderId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if (capacity.returnReportedCount() > 0) {
            throw new ConflictException("A reported customer return must complete the Warehouse and Quality disposition workflow before another shipment is requested.");
        }
        if (capacity.unresolvedCount() > 0) {
            throw new ConflictException("Admin must disposition the failed, refused or discrepant delivery before a follow-up shipment is requested.");
        }
        BigDecimal remainingQuantity = order.orderQuantity().subtract(capacity.accountedQuantity());
        if (remainingQuantity.signum() <= 0 || plannedShipmentQuantity.compareTo(remainingQuantity) > 0) {
            throw new ConflictException("The requested shipment quantity exceeds the Sales Order quantity still requiring delivery.");
        }

        UUID requestId = UUID.randomUUID();
        String requestReference = requestId.toString();
        String productReference = order.specificationCode() + "-v" + order.specificationVersionNumber();
        String customerReference = order.customerName().length() <= 120
                ? order.customerName() : order.customerId().toString();
        jdbc.update("""
                INSERT INTO sales_dispatch_requests
                    (id, sales_order_id, sales_customer_id, box_specification_version_id, quantity_unit_id,
                     request_reference, sales_order_number_snapshot, customer_reference, customer_name_snapshot,
                     product_reference, quantity_unit_code, order_quantity, planned_shipment_quantity,
                     created_by, updated_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, requestId, salesOrderId, order.customerId(), order.boxSpecificationVersionId(),
                order.quantityUnitId(), requestReference, order.salesOrderNumber(), customerReference,
                order.customerName(), productReference, order.quantityUnitCode(), order.orderQuantity(),
                plannedShipmentQuantity, actorId, actorId);
        audit.record(actorId, "SALES_DISPATCH_REQUEST_CREATED", "SALES_DISPATCH_REQUEST", requestId,
                null, null, Map.of("requestReference", requestReference,
                        "salesOrderId", salesOrderId.toString(),
                        "salesOrderReference", order.salesOrderNumber(),
                        "plannedShipmentQuantity", plannedShipmentQuantity.toPlainString(),
                        "orderQuantity", order.orderQuantity().toPlainString(),
                        "quantityUnit", order.quantityUnitCode(),
                        "productReference", productReference));
        return jdbc.query("""
                SELECT id, request_reference, sales_order_id, sales_order_number_snapshot,
                       customer_reference, customer_name_snapshot, product_reference,
                       box_specification_version_id, quantity_unit_code, order_quantity,
                       planned_shipment_quantity, status, dispatch_shipment_id, dispatch_reference, cancellation_reference, cancellation_reason,
                       cancelled_at, cancelled_by, created_at, version
                FROM sales_dispatch_requests WHERE id = ?
                """, (rs, row) -> new SalesDispatchRequestView(
                rs.getObject("id", UUID.class), rs.getString("request_reference"),
                rs.getObject("sales_order_id", UUID.class), rs.getString("sales_order_number_snapshot"),
                rs.getString("customer_reference"), rs.getString("customer_name_snapshot"),
                rs.getString("product_reference"), rs.getObject("box_specification_version_id", UUID.class),
                rs.getString("quantity_unit_code"), rs.getBigDecimal("order_quantity"),
                rs.getBigDecimal("planned_shipment_quantity"), rs.getString("status"),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getString("dispatch_reference"),
                rs.getString("cancellation_reference"), rs.getString("cancellation_reason"),
                rs.getTimestamp("cancelled_at") == null ? null : rs.getTimestamp("cancelled_at").toInstant(),
                rs.getObject("cancelled_by", UUID.class),
                rs.getTimestamp("created_at").toInstant(), rs.getLong("version")), requestId)
                .stream().findFirst().orElseThrow();
    }

    /** Generates a readable yearly Sales Order number while serializing concurrent allocations. */
    private String nextSalesOrderNumber() {
        int year = LocalDate.now().getYear();
        jdbc.execute("SELECT pg_advisory_xact_lock(hashtext('factory-erp-sales-order-number-" + year + "'))");
        Long next = jdbc.queryForObject("""
                SELECT COALESCE(MAX(
                    CAST(SUBSTRING(sales_order_number FROM '^SO-[0-9]{4}-([0-9]+)
        String number = command.salesOrderNumber() == null || command.salesOrderNumber().isBlank()
                ? nextSalesOrderNumber() : required(command.salesOrderNumber(), 60, "Sales Order number");
        if (command.salesGroup() == null) throw new IllegalArgumentException("Sales group is required.");
        if (command.quantity() == null || command.quantity().signum() <= 0) {
            throw new IllegalArgumentException("Order quantity must be greater than zero.");
        }
        if (command.dueDate() == null) throw new IllegalArgumentException("Due date is required.");
        requireCustomer(command.customerId(), command.salesGroup());
        requireActiveUnit(command.quantityUnitId());
        requireActiveSpecificationVersion(command.boxSpecificationVersionId());
        requireBoxUnitForProductionMapping(command.boxSpecificationVersionId(), command.quantityUnitId());

        UUID id = UUID.randomUUID();
        UUID versionId = UUID.randomUUID();
        Map<String, Object> snapshot = orderSnapshot(number, command.customerId(), command.salesGroup(),
                command.boxSpecificationVersionId(), command.quantity(), command.quantityUnitId(),
                command.dueDate(), "DRAFT", command.notes(), 1);
        try {
            jdbc.update("""
                    INSERT INTO sales_orders
                        (id, sales_order_number, customer_id, sales_group, box_specification_version_id,
                         order_quantity, quantity_unit_id, due_date, status, notes, created_by, updated_by)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'DRAFT', ?, ?, ?)
                    """, id, number, command.customerId(), command.salesGroup().name(),
                    command.boxSpecificationVersionId(), command.quantity(), command.quantityUnitId(),
                    command.dueDate(), cleanOptional(command.notes()), actorId, actorId);
            jdbc.update("""
                    INSERT INTO sales_order_versions
                        (id, sales_order_id, version_number, box_specification_version_id,
                         snapshot, change_reason, changed_by)
                    VALUES (?, ?, 1, ?, ?::jsonb, 'Initial order creation', ?)
                    """, versionId, id, command.boxSpecificationVersionId(), writeJson(snapshot), actorId);
        } catch (DuplicateKeyException ex) {
            throw new ConflictException("A Sales Order with this number already exists.");
        }
        audit.record(actorId, "SALES_ORDER_CREATED", "SALES_ORDER", id,
                "Initial order creation", null, snapshot);
        return getOrder(id);
    }

    @Transactional
    public SalesOrderView confirmOrder(UUID id, UUID actorId) {
        OrderCurrent current = lockOrderForDelivery(id);
        if ("CONFIRMED".equalsIgnoreCase(current.status())) return getOrder(id);
        if (!"DRAFT".equalsIgnoreCase(current.status()))
            throw new ConflictException("Only a DRAFT Sales Order can be confirmed.");
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_customer_returns cr
                WHERE cr.sales_order_id = ?
                  AND NOT EXISTS (SELECT 1 FROM sales_customer_return_resolutions rr WHERE rr.sales_customer_return_id = cr.id)
                """, Long.class, id) > 0)
            throw new ConflictException("Resolve every open customer return before confirming the Sales Order.");
        requireCustomer(current.customerId(), current.group());
        requireActiveSpecificationVersion(current.specificationVersionId());
        requireBoxUnitForProductionMapping(current.specificationVersionId(), current.unitId());
        int revision = current.revisionNumber() + 1;
        Map<String,Object> snapshot = orderSnapshot(current.number(),current.customerId(),current.group(),
                current.specificationVersionId(),current.quantity(),current.unitId(),current.dueDate(),
                "CONFIRMED",current.notes(),revision);
        jdbc.update("""
                UPDATE sales_orders SET status='CONFIRMED',updated_by=?,updated_at=CURRENT_TIMESTAMP,
                    revision_number=?,version=version+1
                WHERE id=? AND version=?
                """,actorId,revision,id,current.version());
        jdbc.update("""
                INSERT INTO sales_order_versions(id,sales_order_id,version_number,box_specification_version_id,snapshot,change_reason,changed_by)
                VALUES(?,?,?,?,?::jsonb,'Sales Order confirmed for Production and Dispatch',?)
                """,UUID.randomUUID(),id,revision,current.specificationVersionId(),writeJson(snapshot),actorId);
        List<CommercialTermsCurrent> priorTerms = jdbc.query("""
                SELECT terms_revision,sales_order_revision,unit_rate,currency_code
                FROM sales_order_commercial_terms WHERE sales_order_id=?
                ORDER BY terms_revision DESC LIMIT 1
                """,(rs,row)->new CommercialTermsCurrent(rs.getInt("terms_revision"),rs.getInt("sales_order_revision"),
                rs.getBigDecimal("unit_rate"),rs.getString("currency_code")),id);
        if(!priorTerms.isEmpty()&&priorTerms.get(0).salesOrderRevision()==current.revisionNumber()){
            CommercialTermsCurrent terms=priorTerms.get(0);
            String unitCode=jdbc.queryForObject("SELECT code FROM units_of_measure WHERE id=?",String.class,current.unitId());
            BigDecimal value=terms.unitRate().multiply(current.quantity()).setScale(6,java.math.RoundingMode.HALF_UP);
            jdbc.update("""
                    INSERT INTO sales_order_commercial_terms
                        (id,sales_order_id,terms_revision,sales_order_revision,quantity_snapshot,quantity_unit_code,
                         unit_rate,currency_code,order_value,change_reason,recorded_by)
                    VALUES (?,?,?,?,?,?,?,?,?,'Carried forward on Sales Order confirmation',?)
                    """,UUID.randomUUID(),id,terms.termsRevision()+1,revision,current.quantity(),unitCode,
                    terms.unitRate(),terms.currencyCode(),value,actorId);
        }
        audit.record(actorId,"SALES_ORDER_CONFIRMED","SALES_ORDER",id,
                "Sales Order approved for Production and Dispatch",
                orderSnapshot(current.number(),current.customerId(),current.group(),current.specificationVersionId(),
                        current.quantity(),current.unitId(),current.dueDate(),current.status(),current.notes(),current.revisionNumber()),
                snapshot);
        return getOrder(id);
    }

    @Transactional
    public SalesOrderView amendOrder(UUID id, AmendOrderCommand command, UUID actorId) {
        OrderCurrent current = jdbc.query("""
                SELECT sales_order_number, customer_id, sales_group, box_specification_version_id,
                       order_quantity, quantity_unit_id, due_date, status, notes, revision_number, version
                FROM sales_orders WHERE id = ? FOR UPDATE
                """, (rs, row) -> new OrderCurrent(
                rs.getString("sales_order_number"),
                rs.getObject("customer_id", UUID.class),
                CustomerCategory.valueOf(rs.getString("sales_group")),
                rs.getObject("box_specification_version_id", UUID.class),
                rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class),
                rs.getObject("due_date", LocalDate.class),
                rs.getString("status"), rs.getString("notes"),
                rs.getInt("revision_number"), rs.getLong("version")), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if (current.version() != command.expectedVersion()) {
            throw new ConflictException("This Sales Order changed in another session. Refresh and retry.");
        }
        if ("CLOSED".equalsIgnoreCase(current.status()) || "CANCELLED".equalsIgnoreCase(current.status())) {
            throw new ConflictException("A closed or cancelled Sales Order cannot be amended.");
        }
        if (jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM sales_customer_returns cr
                WHERE cr.sales_order_id = ?
                  AND NOT EXISTS (
                      SELECT 1 FROM sales_customer_return_resolutions rr
                      WHERE rr.sales_customer_return_id = cr.id
                  )
                """, Long.class, id) > 0) {
            throw new ConflictException("A Sales Order cannot be amended while a customer return is awaiting Warehouse, Quality or Admin disposition.");
        }
        String number = command.salesOrderNumber() == null
                ? current.number() : required(command.salesOrderNumber(), 60, "Sales Order number");
        UUID customerId = command.customerId() == null ? current.customerId() : command.customerId();
        CustomerCategory group = command.salesGroup() == null ? current.group() : command.salesGroup();
        UUID specVersionId = command.boxSpecificationVersionId() == null
                ? current.specificationVersionId() : command.boxSpecificationVersionId();
        BigDecimal quantity = command.quantity() == null ? current.quantity() : command.quantity();
        UUID unitId = command.quantityUnitId() == null ? current.unitId() : command.quantityUnitId();
        LocalDate dueDate = command.dueDate() == null ? current.dueDate() : command.dueDate();
        String notes = command.notes() == null ? current.notes() : cleanOptional(command.notes());
        String reason = required(command.changeReason(), 500, "Amendment reason");
        if (quantity.signum() <= 0) throw new IllegalArgumentException("Order quantity must be greater than zero.");
        BigDecimal activeDispatchQuantity = jdbc.queryForObject("""
                SELECT COALESCE(SUM(planned_shipment_quantity), 0)
                FROM sales_dispatch_requests
                WHERE sales_order_id = ? AND status <> 'CANCELLED'
                """, BigDecimal.class, id);
        if (activeDispatchQuantity != null && activeDispatchQuantity.compareTo(quantity) > 0) {
            throw new ConflictException("The amended Sales Order quantity cannot be lower than its active Dispatch Requests.");
        }
        if (!customerId.equals(current.customerId()) || group != current.group()) {
            requireCustomer(customerId, group);
        } else {
            requireCustomerExists(customerId);
        }
        if (!unitId.equals(current.unitId())) requireActiveUnit(unitId);
        if (!specVersionId.equals(current.specificationVersionId())) {
            requireActiveSpecificationVersion(specVersionId);
        }
        requireBoxUnitForProductionMapping(specVersionId, unitId);

        int revision = current.revisionNumber() + 1;
        String nextStatus = "CONFIRMED".equalsIgnoreCase(current.status()) ? "DRAFT" : current.status();
        Map<String, Object> snapshot = orderSnapshot(number, customerId, group, specVersionId,
                quantity, unitId, dueDate, nextStatus, notes, revision);
        UUID versionId = UUID.randomUUID();
        try {
            jdbc.update("""
                    UPDATE sales_orders
                    SET sales_order_number = ?, customer_id = ?, sales_group = ?,
                        box_specification_version_id = ?, order_quantity = ?, quantity_unit_id = ?,
                        due_date = ?, notes = ?, status = ?, updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                        revision_number = ?, version = version + 1
                    WHERE id = ? AND version = ?
                    """, number, customerId, group.name(), specVersionId, quantity, unitId, dueDate,
                    notes, nextStatus, actorId, revision, id, command.expectedVersion());
            jdbc.update("""
                    INSERT INTO sales_order_versions
                        (id, sales_order_id, version_number, box_specification_version_id,
                         snapshot, change_reason, changed_by)
                    VALUES (?, ?, ?, ?, ?::jsonb, ?, ?)
                    """, versionId, id, revision, specVersionId, writeJson(snapshot), reason, actorId);
        } catch (DuplicateKeyException ex) {
            throw new ConflictException("A Sales Order with this number already exists.");
        }
        audit.record(actorId, "SALES_ORDER_AMENDED", "SALES_ORDER", id, reason,
                orderSnapshot(current.number(), current.customerId(), current.group(),
                        current.specificationVersionId(), current.quantity(), current.unitId(),
                        current.dueDate(), current.status(), current.notes(), current.revisionNumber()),
                snapshot);
        // Production owns Job Cards and flags each linked job for review. The
        // adapter participates in this transaction; Sales never edits Production rows.
        productionChanges.markSalesOrderAmended(id, current.number(), number, revision, quantity, reason, actorId);
        return getOrder(id);
    }

    private void requireCustomerExists(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_customers WHERE id = ?", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Sales customer not found.");
    }

    private void requireCustomer(UUID id, CustomerCategory group) {
        CustomerCategory category = jdbc.query("""
                SELECT category FROM sales_customers WHERE id = ? AND active = TRUE
                """, (rs, row) -> CustomerCategory.valueOf(rs.getString(1)), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Active Sales customer not found."));
        if (category != group) throw new IllegalArgumentException("Sales group must match the selected customer's category.");
    }

    private void requireActiveUnit(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM units_of_measure WHERE id = ? AND active = TRUE", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Active quantity unit not found.");
    }

    private void requireBoxUnitForProductionMapping(UUID specificationVersionId, UUID quantityUnitId) {
        record MappingUnit(String unitCode, boolean productionMapped) {}
        MappingUnit mapping = jdbc.query("""
                SELECT u.code,
                       COALESCE(jsonb_exists(v.attributes, 'finishedGoodItemId'), FALSE) AS production_mapped
                FROM sales_box_specification_versions v
                JOIN units_of_measure u ON u.id = ?
                WHERE v.id = ?
                """, (rs, row) -> new MappingUnit(rs.getString("code"), rs.getBoolean("production_mapped")),
                quantityUnitId, specificationVersionId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order quantity unit or Box Specification version was not found."));
        if (mapping.productionMapped() && !"BOX".equalsIgnoreCase(mapping.unitCode())) {
            throw new ConflictException("A Box Specification with a Finished Good/BOM mapping requires Sales Order quantity in BOX.");
        }
    }

    private void requireActiveSpecificationVersion(UUID id) {
        Integer count = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM sales_box_specification_versions v
                JOIN sales_box_specifications s ON s.id = v.specification_id
                WHERE v.id = ? AND s.active = TRUE
                """, Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Active Box Specification version not found.");
    }

    private void requireSpecificationExists(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_box_specifications WHERE id = ?", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Box Specification not found.");
    }

    private String required(String value, int max, String label) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required.");
        String clean = value.trim();
        if (clean.length() > max) throw new IllegalArgumentException(label + " must be " + max + " characters or fewer.");
        return clean;
    }

    private String cleanOptional(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }

    private String writeJson(Map<String, Object> value) {
        try { return json.writeValueAsString(value); }
        catch (JacksonException ex) { throw new IllegalArgumentException("JSON attributes could not be encoded.", ex); }
    }

    private Map<String, Object> readMap(String value) {
        try { return json.readValue(value, MAP_TYPE); }
        catch (JacksonException ex) { throw new IllegalStateException("Stored Sales JSON could not be read.", ex); }
    }

    private Map<String, Object> specificationSnapshot(
            UUID id, String code, String name, boolean active, int version, Map<String, Object> attributes) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("id", id.toString());
        snapshot.put("specificationCode", code);
        snapshot.put("name", name);
        snapshot.put("active", active);
        snapshot.put("versionNumber", version);
        snapshot.put("attributes", attributes);
        return snapshot;
    }

    private Map<String, Object> orderSnapshot(
            String number, UUID customerId, CustomerCategory group, UUID specificationVersionId,
            BigDecimal quantity, UUID unitId, LocalDate dueDate, String status, String notes, int revision) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("salesOrderNumber", number);
        snapshot.put("customerId", customerId.toString());
        snapshot.put("salesGroup", group.name());
        snapshot.put("boxSpecificationVersionId", specificationVersionId.toString());
        snapshot.put("quantity", quantity);
        snapshot.put("quantityUnitId", unitId.toString());
        snapshot.put("dueDate", dueDate.toString());
        snapshot.put("status", status);
        snapshot.put("notes", notes);
        snapshot.put("revisionNumber", revision);
        return snapshot;
    }

    private RowMapper<BoxSpecificationView> specificationRowMapper() {
        return (rs, row) -> new BoxSpecificationView(
                rs.getObject("id", UUID.class), rs.getString("specification_code"), rs.getString("name"),
                rs.getBoolean("active"), nullableUuid(rs, "latest_version_id"),
                nullableInteger(rs, "latest_version_number"),
                rs.getString("latest_attributes") == null ? Map.of() : readMap(rs.getString("latest_attributes")),
                rs.getTimestamp("created_at").toInstant(), rs.getTimestamp("updated_at").toInstant(),
                rs.getLong("version"));
    }

    private RowMapper<SalesOrderView> orderRowMapper() {
        return (rs, row) -> new SalesOrderView(
                rs.getObject("id", UUID.class), rs.getString("sales_order_number"),
                rs.getObject("customer_id", UUID.class), CustomerCategory.valueOf(rs.getString("sales_group")),
                rs.getObject("box_specification_version_id", UUID.class), rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class), rs.getObject("due_date", LocalDate.class),
                rs.getString("status"), rs.getString("notes"), rs.getObject("created_by", UUID.class),
                rs.getObject("updated_by", UUID.class), rs.getTimestamp("created_at").toInstant(),
                rs.getTimestamp("updated_at").toInstant(), rs.getInt("revision_number"), rs.getLong("version"));
    }

    private UUID nullableUuid(ResultSet rs, String column) throws SQLException {
        return rs.getObject(column, UUID.class);
    }

    private Integer nullableInteger(ResultSet rs, String column) throws SQLException {
        Object value = rs.getObject(column);
        return value == null ? null : ((Number) value).intValue();
    }

    public record CreateOrderCommand(String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                     UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                     LocalDate dueDate, String notes) {}
    public record AmendOrderCommand(String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                    UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                    LocalDate dueDate, String notes, String changeReason, long expectedVersion) {}
    public record BoxSpecificationView(UUID id, String specificationCode, String name, boolean active,
                                        UUID latestVersionId, Integer latestVersionNumber,
                                        Map<String, Object> attributes, Instant createdAt, Instant updatedAt,
                                        long version) {}
    public record BoxSpecificationVersionView(UUID id, UUID specificationId, int versionNumber,
                                              Map<String, Object> attributes, String changeReason,
                                              UUID createdBy, Instant createdAt) {}
    public record SalesOrderView(UUID id, String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                 UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                 LocalDate dueDate, String status, String notes, UUID createdBy, UUID updatedBy,
                                 Instant createdAt, Instant updatedAt, int revisionNumber, long version) {}
    public record SalesOrderVersionView(UUID id, UUID salesOrderId, int versionNumber,
                                        UUID boxSpecificationVersionId, Map<String, Object> snapshot,
                                        String changeReason, UUID changedBy, Instant changedAt) {}
    public record CustomerReturnCommand(BigDecimal requestedQuantity, String customerFindings,
            String evidenceReference) {}
    public record CustomerReturnResolutionCommand(String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference) {}
    public record SalesCustomerReturnView(UUID id, String returnReference, UUID salesOrderId,
            UUID salesDispatchRequestId, UUID dispatchShipmentId, BigDecimal requestedQuantity,
            String customerFindings, String evidenceReference, UUID reportedBy, Instant reportedAt,
            String status, long receivedBoxCount, long pendingQualityCount, long qualityApprovedCount,
            long qualityRejectedCount, SalesCustomerReturnResolutionView resolution) {}
    public record SalesCustomerReturnResolutionView(UUID id, String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference, UUID followUpDispatchRequestId,
            UUID resolvedBy, Instant resolvedAt) {}
    private record ReturnCurrent(UUID id, UUID dispatchShipmentId, BigDecimal requestedQuantity) {}
    public record ConfirmDeliveryCommand(String outcome, BigDecimal deliveredQuantity,
            String customerConfirmer, String evidenceReference, String customerFindings) {}
    public record DeliveryResolutionCommand(String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference) {}
    public record SalesDeliveryConfirmationView(UUID id, UUID salesOrderId, UUID salesDispatchRequestId,
            UUID dispatchShipmentId, int revisionNumber, String outcome, BigDecimal deliveredQuantity,
            String customerConfirmer, String evidenceReference, String customerFindings,
            UUID recordedBy, Instant confirmedAt, SalesDeliveryResolutionView resolution) {}
    public record SalesDeliveryResolutionView(UUID id, int revisionNumber, String disposition,
            BigDecimal accountedQuantity, String reason, String reviewedEvidenceReference,
            UUID resolvedBy, Instant resolvedAt) {}
    private record SalesDispatchRequestCurrent(String status, UUID dispatchShipmentId) {}
    private record SalesDeliveryConfirmationCurrent(UUID id, UUID dispatchShipmentId,
            String outcome, BigDecimal deliveredQuantity) {}
    private record DeliveryCapacity(BigDecimal accountedQuantity, long returnReportedCount, long unresolvedCount) {}
    private record DeliveryClosureCheck(BigDecimal orderQuantity, long dispatchedCount,
            long assignedCount, long missingConfirmationCount, long blockedOutcomeCount,
            long unresolvedCount, BigDecimal accountedQuantity, long openReturnCount) {}
    public record SalesDispatchRequestView(UUID id, String requestReference, UUID salesOrderId,
            String salesOrderNumber, String customerReference, String customerName, String productReference,
            UUID boxSpecificationVersionId, String quantityUnitCode, BigDecimal orderQuantity,
            BigDecimal plannedShipmentQuantity, String status, UUID dispatchShipmentId,
            String dispatchReference, String cancellationReference, String cancellationReason,
            Instant cancelledAt, UUID cancelledBy, Instant createdAt, long version) {}
    private record SalesDispatchOrderCurrent(String salesOrderNumber, UUID customerId, String customerName,
            UUID boxSpecificationVersionId, String specificationCode, int specificationVersionNumber,
            BigDecimal orderQuantity, UUID quantityUnitId, String quantityUnitCode, String status) {}

    private record SpecificationMaster(String code, String name, boolean active, long version) {}
    private record CommercialTermsCurrent(int termsRevision,int salesOrderRevision,BigDecimal unitRate,String currencyCode) {}

    private record OrderCurrent(String number, UUID customerId, CustomerCategory group, UUID specificationVersionId,
                                BigDecimal quantity, UUID unitId, LocalDate dueDate, String status, String notes,
                                int revisionNumber, long version) {}
}
) AS BIGINT)
                ), 0) + 1
                FROM sales_orders
                WHERE sales_order_number LIKE ?
                """, Long.class, "SO-" + year + "-%");
        return "SO-" + year + "-" + String.format("%05d", next == null ? 1L : next);
    }

    @Transactional
    public SalesOrderView createOrder(CreateOrderCommand command, UUID actorId) {
        String number = command.salesOrderNumber() == null || command.salesOrderNumber().isBlank()
                ? nextSalesOrderNumber() : required(command.salesOrderNumber(), 60, "Sales Order number");
        if (command.salesGroup() == null) throw new IllegalArgumentException("Sales group is required.");
        if (command.quantity() == null || command.quantity().signum() <= 0) {
            throw new IllegalArgumentException("Order quantity must be greater than zero.");
        }
        if (command.dueDate() == null) throw new IllegalArgumentException("Due date is required.");
        requireCustomer(command.customerId(), command.salesGroup());
        requireActiveUnit(command.quantityUnitId());
        requireActiveSpecificationVersion(command.boxSpecificationVersionId());
        requireBoxUnitForProductionMapping(command.boxSpecificationVersionId(), command.quantityUnitId());

        UUID id = UUID.randomUUID();
        UUID versionId = UUID.randomUUID();
        Map<String, Object> snapshot = orderSnapshot(number, command.customerId(), command.salesGroup(),
                command.boxSpecificationVersionId(), command.quantity(), command.quantityUnitId(),
                command.dueDate(), "DRAFT", command.notes(), 1);
        try {
            jdbc.update("""
                    INSERT INTO sales_orders
                        (id, sales_order_number, customer_id, sales_group, box_specification_version_id,
                         order_quantity, quantity_unit_id, due_date, status, notes, created_by, updated_by)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'DRAFT', ?, ?, ?)
                    """, id, number, command.customerId(), command.salesGroup().name(),
                    command.boxSpecificationVersionId(), command.quantity(), command.quantityUnitId(),
                    command.dueDate(), cleanOptional(command.notes()), actorId, actorId);
            jdbc.update("""
                    INSERT INTO sales_order_versions
                        (id, sales_order_id, version_number, box_specification_version_id,
                         snapshot, change_reason, changed_by)
                    VALUES (?, ?, 1, ?, ?::jsonb, 'Initial order creation', ?)
                    """, versionId, id, command.boxSpecificationVersionId(), writeJson(snapshot), actorId);
        } catch (DuplicateKeyException ex) {
            throw new ConflictException("A Sales Order with this number already exists.");
        }
        audit.record(actorId, "SALES_ORDER_CREATED", "SALES_ORDER", id,
                "Initial order creation", null, snapshot);
        return getOrder(id);
    }

    @Transactional
    public SalesOrderView confirmOrder(UUID id, UUID actorId) {
        OrderCurrent current = lockOrderForDelivery(id);
        if ("CONFIRMED".equalsIgnoreCase(current.status())) return getOrder(id);
        if (!"DRAFT".equalsIgnoreCase(current.status()))
            throw new ConflictException("Only a DRAFT Sales Order can be confirmed.");
        if (jdbc.queryForObject("""
                SELECT COUNT(*) FROM sales_customer_returns cr
                WHERE cr.sales_order_id = ?
                  AND NOT EXISTS (SELECT 1 FROM sales_customer_return_resolutions rr WHERE rr.sales_customer_return_id = cr.id)
                """, Long.class, id) > 0)
            throw new ConflictException("Resolve every open customer return before confirming the Sales Order.");
        requireCustomer(current.customerId(), current.group());
        requireActiveSpecificationVersion(current.specificationVersionId());
        requireBoxUnitForProductionMapping(current.specificationVersionId(), current.unitId());
        int revision = current.revisionNumber() + 1;
        Map<String,Object> snapshot = orderSnapshot(current.number(),current.customerId(),current.group(),
                current.specificationVersionId(),current.quantity(),current.unitId(),current.dueDate(),
                "CONFIRMED",current.notes(),revision);
        jdbc.update("""
                UPDATE sales_orders SET status='CONFIRMED',updated_by=?,updated_at=CURRENT_TIMESTAMP,
                    revision_number=?,version=version+1
                WHERE id=? AND version=?
                """,actorId,revision,id,current.version());
        jdbc.update("""
                INSERT INTO sales_order_versions(id,sales_order_id,version_number,box_specification_version_id,snapshot,change_reason,changed_by)
                VALUES(?,?,?,?,?::jsonb,'Sales Order confirmed for Production and Dispatch',?)
                """,UUID.randomUUID(),id,revision,current.specificationVersionId(),writeJson(snapshot),actorId);
        List<CommercialTermsCurrent> priorTerms = jdbc.query("""
                SELECT terms_revision,sales_order_revision,unit_rate,currency_code
                FROM sales_order_commercial_terms WHERE sales_order_id=?
                ORDER BY terms_revision DESC LIMIT 1
                """,(rs,row)->new CommercialTermsCurrent(rs.getInt("terms_revision"),rs.getInt("sales_order_revision"),
                rs.getBigDecimal("unit_rate"),rs.getString("currency_code")),id);
        if(!priorTerms.isEmpty()&&priorTerms.get(0).salesOrderRevision()==current.revisionNumber()){
            CommercialTermsCurrent terms=priorTerms.get(0);
            String unitCode=jdbc.queryForObject("SELECT code FROM units_of_measure WHERE id=?",String.class,current.unitId());
            BigDecimal value=terms.unitRate().multiply(current.quantity()).setScale(6,java.math.RoundingMode.HALF_UP);
            jdbc.update("""
                    INSERT INTO sales_order_commercial_terms
                        (id,sales_order_id,terms_revision,sales_order_revision,quantity_snapshot,quantity_unit_code,
                         unit_rate,currency_code,order_value,change_reason,recorded_by)
                    VALUES (?,?,?,?,?,?,?,?,?,'Carried forward on Sales Order confirmation',?)
                    """,UUID.randomUUID(),id,terms.termsRevision()+1,revision,current.quantity(),unitCode,
                    terms.unitRate(),terms.currencyCode(),value,actorId);
        }
        audit.record(actorId,"SALES_ORDER_CONFIRMED","SALES_ORDER",id,
                "Sales Order approved for Production and Dispatch",
                orderSnapshot(current.number(),current.customerId(),current.group(),current.specificationVersionId(),
                        current.quantity(),current.unitId(),current.dueDate(),current.status(),current.notes(),current.revisionNumber()),
                snapshot);
        return getOrder(id);
    }

    @Transactional
    public SalesOrderView amendOrder(UUID id, AmendOrderCommand command, UUID actorId) {
        OrderCurrent current = jdbc.query("""
                SELECT sales_order_number, customer_id, sales_group, box_specification_version_id,
                       order_quantity, quantity_unit_id, due_date, status, notes, revision_number, version
                FROM sales_orders WHERE id = ? FOR UPDATE
                """, (rs, row) -> new OrderCurrent(
                rs.getString("sales_order_number"),
                rs.getObject("customer_id", UUID.class),
                CustomerCategory.valueOf(rs.getString("sales_group")),
                rs.getObject("box_specification_version_id", UUID.class),
                rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class),
                rs.getObject("due_date", LocalDate.class),
                rs.getString("status"), rs.getString("notes"),
                rs.getInt("revision_number"), rs.getLong("version")), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order not found."));
        if (current.version() != command.expectedVersion()) {
            throw new ConflictException("This Sales Order changed in another session. Refresh and retry.");
        }
        if ("CLOSED".equalsIgnoreCase(current.status()) || "CANCELLED".equalsIgnoreCase(current.status())) {
            throw new ConflictException("A closed or cancelled Sales Order cannot be amended.");
        }
        if (jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM sales_customer_returns cr
                WHERE cr.sales_order_id = ?
                  AND NOT EXISTS (
                      SELECT 1 FROM sales_customer_return_resolutions rr
                      WHERE rr.sales_customer_return_id = cr.id
                  )
                """, Long.class, id) > 0) {
            throw new ConflictException("A Sales Order cannot be amended while a customer return is awaiting Warehouse, Quality or Admin disposition.");
        }
        String number = command.salesOrderNumber() == null
                ? current.number() : required(command.salesOrderNumber(), 60, "Sales Order number");
        UUID customerId = command.customerId() == null ? current.customerId() : command.customerId();
        CustomerCategory group = command.salesGroup() == null ? current.group() : command.salesGroup();
        UUID specVersionId = command.boxSpecificationVersionId() == null
                ? current.specificationVersionId() : command.boxSpecificationVersionId();
        BigDecimal quantity = command.quantity() == null ? current.quantity() : command.quantity();
        UUID unitId = command.quantityUnitId() == null ? current.unitId() : command.quantityUnitId();
        LocalDate dueDate = command.dueDate() == null ? current.dueDate() : command.dueDate();
        String notes = command.notes() == null ? current.notes() : cleanOptional(command.notes());
        String reason = required(command.changeReason(), 500, "Amendment reason");
        if (quantity.signum() <= 0) throw new IllegalArgumentException("Order quantity must be greater than zero.");
        BigDecimal activeDispatchQuantity = jdbc.queryForObject("""
                SELECT COALESCE(SUM(planned_shipment_quantity), 0)
                FROM sales_dispatch_requests
                WHERE sales_order_id = ? AND status <> 'CANCELLED'
                """, BigDecimal.class, id);
        if (activeDispatchQuantity != null && activeDispatchQuantity.compareTo(quantity) > 0) {
            throw new ConflictException("The amended Sales Order quantity cannot be lower than its active Dispatch Requests.");
        }
        if (!customerId.equals(current.customerId()) || group != current.group()) {
            requireCustomer(customerId, group);
        } else {
            requireCustomerExists(customerId);
        }
        if (!unitId.equals(current.unitId())) requireActiveUnit(unitId);
        if (!specVersionId.equals(current.specificationVersionId())) {
            requireActiveSpecificationVersion(specVersionId);
        }
        requireBoxUnitForProductionMapping(specVersionId, unitId);

        int revision = current.revisionNumber() + 1;
        String nextStatus = "CONFIRMED".equalsIgnoreCase(current.status()) ? "DRAFT" : current.status();
        Map<String, Object> snapshot = orderSnapshot(number, customerId, group, specVersionId,
                quantity, unitId, dueDate, nextStatus, notes, revision);
        UUID versionId = UUID.randomUUID();
        try {
            jdbc.update("""
                    UPDATE sales_orders
                    SET sales_order_number = ?, customer_id = ?, sales_group = ?,
                        box_specification_version_id = ?, order_quantity = ?, quantity_unit_id = ?,
                        due_date = ?, notes = ?, status = ?, updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                        revision_number = ?, version = version + 1
                    WHERE id = ? AND version = ?
                    """, number, customerId, group.name(), specVersionId, quantity, unitId, dueDate,
                    notes, nextStatus, actorId, revision, id, command.expectedVersion());
            jdbc.update("""
                    INSERT INTO sales_order_versions
                        (id, sales_order_id, version_number, box_specification_version_id,
                         snapshot, change_reason, changed_by)
                    VALUES (?, ?, ?, ?, ?::jsonb, ?, ?)
                    """, versionId, id, revision, specVersionId, writeJson(snapshot), reason, actorId);
        } catch (DuplicateKeyException ex) {
            throw new ConflictException("A Sales Order with this number already exists.");
        }
        audit.record(actorId, "SALES_ORDER_AMENDED", "SALES_ORDER", id, reason,
                orderSnapshot(current.number(), current.customerId(), current.group(),
                        current.specificationVersionId(), current.quantity(), current.unitId(),
                        current.dueDate(), current.status(), current.notes(), current.revisionNumber()),
                snapshot);
        // Production owns Job Cards and flags each linked job for review. The
        // adapter participates in this transaction; Sales never edits Production rows.
        productionChanges.markSalesOrderAmended(id, current.number(), number, revision, quantity, reason, actorId);
        return getOrder(id);
    }

    private void requireCustomerExists(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_customers WHERE id = ?", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Sales customer not found.");
    }

    private void requireCustomer(UUID id, CustomerCategory group) {
        CustomerCategory category = jdbc.query("""
                SELECT category FROM sales_customers WHERE id = ? AND active = TRUE
                """, (rs, row) -> CustomerCategory.valueOf(rs.getString(1)), id).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Active Sales customer not found."));
        if (category != group) throw new IllegalArgumentException("Sales group must match the selected customer's category.");
    }

    private void requireActiveUnit(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM units_of_measure WHERE id = ? AND active = TRUE", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Active quantity unit not found.");
    }

    private void requireBoxUnitForProductionMapping(UUID specificationVersionId, UUID quantityUnitId) {
        record MappingUnit(String unitCode, boolean productionMapped) {}
        MappingUnit mapping = jdbc.query("""
                SELECT u.code,
                       COALESCE(jsonb_exists(v.attributes, 'finishedGoodItemId'), FALSE) AS production_mapped
                FROM sales_box_specification_versions v
                JOIN units_of_measure u ON u.id = ?
                WHERE v.id = ?
                """, (rs, row) -> new MappingUnit(rs.getString("code"), rs.getBoolean("production_mapped")),
                quantityUnitId, specificationVersionId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Sales Order quantity unit or Box Specification version was not found."));
        if (mapping.productionMapped() && !"BOX".equalsIgnoreCase(mapping.unitCode())) {
            throw new ConflictException("A Box Specification with a Finished Good/BOM mapping requires Sales Order quantity in BOX.");
        }
    }

    private void requireActiveSpecificationVersion(UUID id) {
        Integer count = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM sales_box_specification_versions v
                JOIN sales_box_specifications s ON s.id = v.specification_id
                WHERE v.id = ? AND s.active = TRUE
                """, Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Active Box Specification version not found.");
    }

    private void requireSpecificationExists(UUID id) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM sales_box_specifications WHERE id = ?", Integer.class, id);
        if (count == null || count == 0) throw new NotFoundException("Box Specification not found.");
    }

    private String required(String value, int max, String label) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required.");
        String clean = value.trim();
        if (clean.length() > max) throw new IllegalArgumentException(label + " must be " + max + " characters or fewer.");
        return clean;
    }

    private String cleanOptional(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }

    private String writeJson(Map<String, Object> value) {
        try { return json.writeValueAsString(value); }
        catch (JacksonException ex) { throw new IllegalArgumentException("JSON attributes could not be encoded.", ex); }
    }

    private Map<String, Object> readMap(String value) {
        try { return json.readValue(value, MAP_TYPE); }
        catch (JacksonException ex) { throw new IllegalStateException("Stored Sales JSON could not be read.", ex); }
    }

    private Map<String, Object> specificationSnapshot(
            UUID id, String code, String name, boolean active, int version, Map<String, Object> attributes) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("id", id.toString());
        snapshot.put("specificationCode", code);
        snapshot.put("name", name);
        snapshot.put("active", active);
        snapshot.put("versionNumber", version);
        snapshot.put("attributes", attributes);
        return snapshot;
    }

    private Map<String, Object> orderSnapshot(
            String number, UUID customerId, CustomerCategory group, UUID specificationVersionId,
            BigDecimal quantity, UUID unitId, LocalDate dueDate, String status, String notes, int revision) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("salesOrderNumber", number);
        snapshot.put("customerId", customerId.toString());
        snapshot.put("salesGroup", group.name());
        snapshot.put("boxSpecificationVersionId", specificationVersionId.toString());
        snapshot.put("quantity", quantity);
        snapshot.put("quantityUnitId", unitId.toString());
        snapshot.put("dueDate", dueDate.toString());
        snapshot.put("status", status);
        snapshot.put("notes", notes);
        snapshot.put("revisionNumber", revision);
        return snapshot;
    }

    private RowMapper<BoxSpecificationView> specificationRowMapper() {
        return (rs, row) -> new BoxSpecificationView(
                rs.getObject("id", UUID.class), rs.getString("specification_code"), rs.getString("name"),
                rs.getBoolean("active"), nullableUuid(rs, "latest_version_id"),
                nullableInteger(rs, "latest_version_number"),
                rs.getString("latest_attributes") == null ? Map.of() : readMap(rs.getString("latest_attributes")),
                rs.getTimestamp("created_at").toInstant(), rs.getTimestamp("updated_at").toInstant(),
                rs.getLong("version"));
    }

    private RowMapper<SalesOrderView> orderRowMapper() {
        return (rs, row) -> new SalesOrderView(
                rs.getObject("id", UUID.class), rs.getString("sales_order_number"),
                rs.getObject("customer_id", UUID.class), CustomerCategory.valueOf(rs.getString("sales_group")),
                rs.getObject("box_specification_version_id", UUID.class), rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class), rs.getObject("due_date", LocalDate.class),
                rs.getString("status"), rs.getString("notes"), rs.getObject("created_by", UUID.class),
                rs.getObject("updated_by", UUID.class), rs.getTimestamp("created_at").toInstant(),
                rs.getTimestamp("updated_at").toInstant(), rs.getInt("revision_number"), rs.getLong("version"));
    }

    private UUID nullableUuid(ResultSet rs, String column) throws SQLException {
        return rs.getObject(column, UUID.class);
    }

    private Integer nullableInteger(ResultSet rs, String column) throws SQLException {
        Object value = rs.getObject(column);
        return value == null ? null : ((Number) value).intValue();
    }

    public record CreateOrderCommand(String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                     UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                     LocalDate dueDate, String notes) {}
    public record AmendOrderCommand(String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                    UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                    LocalDate dueDate, String notes, String changeReason, long expectedVersion) {}
    public record BoxSpecificationView(UUID id, String specificationCode, String name, boolean active,
                                        UUID latestVersionId, Integer latestVersionNumber,
                                        Map<String, Object> attributes, Instant createdAt, Instant updatedAt,
                                        long version) {}
    public record BoxSpecificationVersionView(UUID id, UUID specificationId, int versionNumber,
                                              Map<String, Object> attributes, String changeReason,
                                              UUID createdBy, Instant createdAt) {}
    public record SalesOrderView(UUID id, String salesOrderNumber, UUID customerId, CustomerCategory salesGroup,
                                 UUID boxSpecificationVersionId, BigDecimal quantity, UUID quantityUnitId,
                                 LocalDate dueDate, String status, String notes, UUID createdBy, UUID updatedBy,
                                 Instant createdAt, Instant updatedAt, int revisionNumber, long version) {}
    public record SalesOrderVersionView(UUID id, UUID salesOrderId, int versionNumber,
                                        UUID boxSpecificationVersionId, Map<String, Object> snapshot,
                                        String changeReason, UUID changedBy, Instant changedAt) {}
    public record CustomerReturnCommand(BigDecimal requestedQuantity, String customerFindings,
            String evidenceReference) {}
    public record CustomerReturnResolutionCommand(String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference) {}
    public record SalesCustomerReturnView(UUID id, String returnReference, UUID salesOrderId,
            UUID salesDispatchRequestId, UUID dispatchShipmentId, BigDecimal requestedQuantity,
            String customerFindings, String evidenceReference, UUID reportedBy, Instant reportedAt,
            String status, long receivedBoxCount, long pendingQualityCount, long qualityApprovedCount,
            long qualityRejectedCount, SalesCustomerReturnResolutionView resolution) {}
    public record SalesCustomerReturnResolutionView(UUID id, String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference, UUID followUpDispatchRequestId,
            UUID resolvedBy, Instant resolvedAt) {}
    private record ReturnCurrent(UUID id, UUID dispatchShipmentId, BigDecimal requestedQuantity) {}
    public record ConfirmDeliveryCommand(String outcome, BigDecimal deliveredQuantity,
            String customerConfirmer, String evidenceReference, String customerFindings) {}
    public record DeliveryResolutionCommand(String disposition, BigDecimal accountedQuantity,
            String reason, String reviewedEvidenceReference) {}
    public record SalesDeliveryConfirmationView(UUID id, UUID salesOrderId, UUID salesDispatchRequestId,
            UUID dispatchShipmentId, int revisionNumber, String outcome, BigDecimal deliveredQuantity,
            String customerConfirmer, String evidenceReference, String customerFindings,
            UUID recordedBy, Instant confirmedAt, SalesDeliveryResolutionView resolution) {}
    public record SalesDeliveryResolutionView(UUID id, int revisionNumber, String disposition,
            BigDecimal accountedQuantity, String reason, String reviewedEvidenceReference,
            UUID resolvedBy, Instant resolvedAt) {}
    private record SalesDispatchRequestCurrent(String status, UUID dispatchShipmentId) {}
    private record SalesDeliveryConfirmationCurrent(UUID id, UUID dispatchShipmentId,
            String outcome, BigDecimal deliveredQuantity) {}
    private record DeliveryCapacity(BigDecimal accountedQuantity, long returnReportedCount, long unresolvedCount) {}
    private record DeliveryClosureCheck(BigDecimal orderQuantity, long dispatchedCount,
            long assignedCount, long missingConfirmationCount, long blockedOutcomeCount,
            long unresolvedCount, BigDecimal accountedQuantity, long openReturnCount) {}
    public record SalesDispatchRequestView(UUID id, String requestReference, UUID salesOrderId,
            String salesOrderNumber, String customerReference, String customerName, String productReference,
            UUID boxSpecificationVersionId, String quantityUnitCode, BigDecimal orderQuantity,
            BigDecimal plannedShipmentQuantity, String status, UUID dispatchShipmentId,
            String dispatchReference, String cancellationReference, String cancellationReason,
            Instant cancelledAt, UUID cancelledBy, Instant createdAt, long version) {}
    private record SalesDispatchOrderCurrent(String salesOrderNumber, UUID customerId, String customerName,
            UUID boxSpecificationVersionId, String specificationCode, int specificationVersionNumber,
            BigDecimal orderQuantity, UUID quantityUnitId, String quantityUnitCode, String status) {}

    private record SpecificationMaster(String code, String name, boolean active, long version) {}
    private record CommercialTermsCurrent(int termsRevision,int salesOrderRevision,BigDecimal unitRate,String currencyCode) {}

    private record OrderCurrent(String number, UUID customerId, CustomerCategory group, UUID specificationVersionId,
                                BigDecimal quantity, UUID unitId, LocalDate dueDate, String status, String notes,
                                int revisionNumber, long version) {}
}
