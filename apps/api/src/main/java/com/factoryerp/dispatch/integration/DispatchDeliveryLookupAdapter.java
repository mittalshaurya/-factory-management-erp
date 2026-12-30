package com.factoryerp.dispatch.integration;

import com.factoryerp.integration.dispatch.DispatchDeliveryLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Dispatch-owned read adapter; Sales consumes a snapshot instead of querying Dispatch tables. */
@Service
public class DispatchDeliveryLookupAdapter implements DispatchDeliveryLookup {
    private final JdbcTemplate jdbc;

    public DispatchDeliveryLookupAdapter(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<DispatchDeliverySnapshot> findShipment(UUID shipmentId) {
        if (shipmentId == null) return Optional.empty();
        return jdbc.query("""
                SELECT id, dispatch_reference, status, actual_loaded_quantity,
                       factory_exit_at, transporter_delivery_status
                FROM dispatch_shipments
                WHERE id = ?
                """, (rs, row) -> new DispatchDeliverySnapshot(
                rs.getObject("id", UUID.class),
                rs.getString("dispatch_reference"),
                rs.getString("status"),
                rs.getBigDecimal("actual_loaded_quantity"),
                rs.getTimestamp("factory_exit_at") == null ? null : rs.getTimestamp("factory_exit_at").toInstant(),
                rs.getString("transporter_delivery_status")), shipmentId).stream().findFirst();
    }
}
