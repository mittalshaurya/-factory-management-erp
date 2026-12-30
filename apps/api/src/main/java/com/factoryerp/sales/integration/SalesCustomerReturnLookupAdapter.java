package com.factoryerp.sales.integration;

import com.factoryerp.integration.sales.SalesCustomerReturnLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

@Component
public class SalesCustomerReturnLookupAdapter implements SalesCustomerReturnLookup {
    private final JdbcTemplate jdbc;

    public SalesCustomerReturnLookupAdapter(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }


    @Override
    @Transactional(readOnly = true)
    public java.util.List<SalesCustomerReturnSnapshot> listReportedReturns() {
        return jdbc.query("""
                SELECT id, return_reference, dispatch_shipment_id, requested_quantity
                FROM sales_customer_returns cr
                WHERE NOT EXISTS (
                    SELECT 1 FROM sales_customer_return_resolutions resolution
                    WHERE resolution.sales_customer_return_id = cr.id
                )
                ORDER BY cr.reported_at, cr.return_reference
                """, (rs, row) -> new SalesCustomerReturnSnapshot(
                rs.getObject("id", UUID.class), rs.getString("return_reference"),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getBigDecimal("requested_quantity")));
    }

    @Override
    @Transactional
    public Optional<SalesCustomerReturnSnapshot> findReturn(UUID returnId) {
        if (returnId == null) return Optional.empty();
        return jdbc.query("""
                SELECT id, return_reference, dispatch_shipment_id, requested_quantity
                FROM sales_customer_returns
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new SalesCustomerReturnSnapshot(
                rs.getObject("id", UUID.class), rs.getString("return_reference"),
                rs.getObject("dispatch_shipment_id", UUID.class), rs.getBigDecimal("requested_quantity")), returnId).stream().findFirst();
    }
}
