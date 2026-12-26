package com.factoryerp.sync;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.HashSet;
import java.util.UUID;

@Service
@ConditionalOnProperty(prefix = "erp.sync.inbound", name = "enabled", havingValue = "true")
public class SyncInboundService {
    private static final int MAX_BATCH_SIZE = 100;
    private final JdbcTemplate jdbc;
    private final UUID allowedSourceNodeId;

    public SyncInboundService(JdbcTemplate jdbc,
                              @Value("${erp.sync.inbound.allowed-source-node-id:}") String allowedSourceNodeId,
                              @Value("${erp.sync.replica.read-only:false}") boolean replicaReadOnly) {
        this.jdbc = jdbc;
        if (!replicaReadOnly) {
            throw new IllegalStateException("Inbound ERP sync may only run on a read-only replica node.");
        }
        try {
            if (allowedSourceNodeId == null || allowedSourceNodeId.isBlank()) {
                throw new IllegalStateException("ERP inbound sync requires ERP_SYNC_ALLOWED_SOURCE_NODE_ID.");
            }
            this.allowedSourceNodeId = UUID.fromString(allowedSourceNodeId);
        } catch (RuntimeException exception) {
            throw new IllegalStateException("ERP inbound sync source node ID must be a UUID.");
        }
    }

    public void requireAllowedSourceNode(String sourceNodeId) {
        UUID supplied;
        try {
            supplied = UUID.fromString(sourceNodeId);
        } catch (RuntimeException exception) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Unapproved replication source node.");
        }
        if (!allowedSourceNodeId.equals(supplied)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Unapproved replication source node.");
        }
    }

    @Transactional
    public SyncBatchAck apply(SyncBatchRequest batch) {
        if (batch == null || batch.sourceNodeId() == null || batch.events() == null
                || batch.events().isEmpty() || batch.events().size() > MAX_BATCH_SIZE) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid replication batch.");
        }
        requireAllowedSourceNode(batch.sourceNodeId().toString());
        var ids = new HashSet<UUID>();
        int applied = 0;
        long previousSequence = 0;
        for (SyncEventEnvelope event : batch.events()) {
            if (event == null || event.eventId() == null || !ids.add(event.eventId())
                    || event.sequenceId() <= previousSequence || !"public".equals(event.schemaName())
                    || event.tableName() == null || event.tableName().isBlank()
                    || event.operation() == null || event.operation().length() != 1
                    || event.primaryKey() == null || !event.primaryKey().isObject()
                    || (!"D".equals(event.operation())
                    && (event.rowData() == null || !event.rowData().isObject()))) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid replication event or sequence order.");
            }
            previousSequence = event.sequenceId();
            Boolean newlyApplied = jdbc.queryForObject("""
                    SELECT erp_sync_apply_event(
                        ?, ?, ?, ?, ?, ?::jsonb, ?::jsonb
                    )
                    """, Boolean.class,
                    event.eventId(), batch.sourceNodeId(), event.schemaName(), event.tableName(),
                    event.operation(), event.primaryKey().toString(),
                    event.rowData() == null ? null : event.rowData().toString());
            if (Boolean.TRUE.equals(newlyApplied)) applied++;
        }
        return new SyncBatchAck(batch.events().size(), applied);
    }
}
