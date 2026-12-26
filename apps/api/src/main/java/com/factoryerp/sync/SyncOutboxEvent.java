package com.factoryerp.sync;

import com.fasterxml.jackson.databind.JsonNode;

import java.time.Instant;
import java.util.UUID;

public record SyncOutboxEvent(
        UUID eventId,
        long sequenceId,
        String schemaName,
        String tableName,
        String operation,
        JsonNode primaryKey,
        JsonNode rowData,
        Instant createdAt,
        int attemptCount
) {
    public SyncEventEnvelope envelope() {
        return new SyncEventEnvelope(eventId, sequenceId, schemaName, tableName,
                operation, primaryKey, rowData, createdAt);
    }
}
