package com.factoryerp.sales.integration;

import com.factoryerp.integration.sales.SalesOrderProductionLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Sales-owned read adapter; Production does not query Sales tables directly. */
@Service
public class SalesOrderProductionLookupAdapter implements SalesOrderProductionLookup {
    private static final String SELECT = """
            SELECT so.id, so.sales_order_number, c.name AS customer_name,
                   so.box_specification_version_id, s.specification_code, s.name AS specification_name,
                   sv.version_number AS specification_version_number,
                   jsonb_build_object(
                       'specificationId', s.id,
                       'specificationCode', s.specification_code,
                       'specificationName', s.name,
                       'versionId', sv.id,
                       'versionNumber', sv.version_number,
                       'attributes', sv.attributes
                   )::text AS specification_snapshot,
                   NULLIF(sv.attributes ->> 'finishedGoodItemId', '') AS finished_good_item_id,
                   CASE WHEN jsonb_typeof(sv.attributes -> 'billOfMaterials') = 'array'
                        THEN jsonb_array_length(sv.attributes -> 'billOfMaterials') > 0
                        ELSE FALSE END AS bill_of_materials_configured,
                   so.order_quantity, so.quantity_unit_id, u.code AS quantity_unit_code,
                   so.due_date, so.status, so.revision_number
            FROM sales_orders so
            JOIN sales_customers c ON c.id = so.customer_id
            JOIN sales_box_specification_versions sv ON sv.id = so.box_specification_version_id
            JOIN sales_box_specifications s ON s.id = sv.specification_id
            JOIN units_of_measure u ON u.id = so.quantity_unit_id
            """;

    private final JdbcTemplate jdbc;

    public SalesOrderProductionLookupAdapter(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    @Transactional(readOnly = true)
    public List<ProductionOrderSnapshot> listOrders() {
        return jdbc.query(SELECT + " ORDER BY so.due_date, so.sales_order_number, so.id",
                (rs, row) -> map(rs));
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<ProductionOrderSnapshot> findOrder(UUID salesOrderId) {
        if (salesOrderId == null) return Optional.empty();
        return jdbc.query(SELECT + " WHERE so.id = ?", (rs, row) -> map(rs), salesOrderId)
                .stream().findFirst();
    }

    @Override
    @Transactional
    public Optional<ProductionOrderSnapshot> findOrderForUpdate(UUID salesOrderId) {
        if (salesOrderId == null) return Optional.empty();
        return jdbc.query(SELECT + " WHERE so.id = ? FOR UPDATE OF so",
                (rs, row) -> map(rs), salesOrderId).stream().findFirst();
    }

    private ProductionOrderSnapshot map(java.sql.ResultSet rs) throws java.sql.SQLException {
        return new ProductionOrderSnapshot(
                rs.getObject("id", UUID.class),
                rs.getString("sales_order_number"),
                rs.getString("customer_name"),
                rs.getObject("box_specification_version_id", UUID.class),
                rs.getString("specification_code"),
                rs.getString("specification_name"),
                rs.getInt("specification_version_number"),
                rs.getString("specification_snapshot"),
                parseUuid(rs.getString("finished_good_item_id")),
                rs.getBoolean("bill_of_materials_configured"),
                rs.getBigDecimal("order_quantity"),
                rs.getObject("quantity_unit_id", UUID.class),
                rs.getString("quantity_unit_code"),
                rs.getObject("due_date", java.time.LocalDate.class),
                rs.getString("status"),
                rs.getInt("revision_number"));
    }

    private static UUID parseUuid(String value) {
        if (value == null || value.isBlank()) return null;
        try {
            return UUID.fromString(value);
        } catch (IllegalArgumentException ignored) {
            return null;
        }
    }
}
