package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.production.ProductionSalesOrderChangePort;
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

    public SalesOrderService(JdbcTemplate jdbc, AuditService audit, JsonMapper json,
                             ProductionSalesOrderChangePort productionChanges,
                             DispatchSalesRequestCancellationPort dispatchCancellations) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.json = json;
        this.productionChanges = productionChanges;
        this.dispatchCancellations = dispatchCancellations;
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
        Map<String, Object> cleanAttributes = attributes == null ? Map.of() : new LinkedHashMap<>(attributes);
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
        if (plannedShipmentQuantity.compareTo(order.orderQuantity()) > 0) {
            throw new ConflictException("A shipment request cannot exceed the Sales Order quantity.");
        }
        BigDecimal alreadyRequested = jdbc.queryForObject("""
                SELECT COALESCE(SUM(planned_shipment_quantity), 0)
                FROM sales_dispatch_requests
                WHERE sales_order_id = ? AND status <> 'CANCELLED'
                """, BigDecimal.class, salesOrderId);
        if ((alreadyRequested == null ? BigDecimal.ZERO : alreadyRequested).add(plannedShipmentQuantity)
                .compareTo(order.orderQuantity()) > 0) {
            throw new ConflictException("Active Dispatch Requests cannot exceed the remaining Sales Order quantity.");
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

    @Transactional
    public SalesOrderView createOrder(CreateOrderCommand command, UUID actorId) {
        String number = required(command.salesOrderNumber(), 60, "Sales Order number");
        if (command.salesGroup() == null) throw new IllegalArgumentException("Sales group is required.");
        if (command.quantity() == null || command.quantity().signum() <= 0) {
            throw new IllegalArgumentException("Order quantity must be greater than zero.");
        }
        if (command.dueDate() == null) throw new IllegalArgumentException("Due date is required.");
        requireCustomer(command.customerId(), command.salesGroup());
        requireActiveUnit(command.quantityUnitId());
        requireActiveSpecificationVersion(command.boxSpecificationVersionId());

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

        int revision = current.revisionNumber() + 1;
        Map<String, Object> snapshot = orderSnapshot(number, customerId, group, specVersionId,
                quantity, unitId, dueDate, current.status(), notes, revision);
        UUID versionId = UUID.randomUUID();
        try {
            jdbc.update("""
                    UPDATE sales_orders
                    SET sales_order_number = ?, customer_id = ?, sales_group = ?,
                        box_specification_version_id = ?, order_quantity = ?, quantity_unit_id = ?,
                        due_date = ?, notes = ?, updated_by = ?, updated_at = CURRENT_TIMESTAMP,
                        revision_number = ?, version = version + 1
                    WHERE id = ? AND version = ?
                    """, number, customerId, group.name(), specVersionId, quantity, unitId, dueDate,
                    notes, actorId, revision, id, command.expectedVersion());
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
        productionChanges.markSalesOrderAmended(id, current.number(), number, revision, reason, actorId);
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
    private record OrderCurrent(String number, UUID customerId, CustomerCategory group, UUID specificationVersionId,
                                BigDecimal quantity, UUID unitId, LocalDate dueDate, String status, String notes,
                                int revisionNumber, long version) {}
}
