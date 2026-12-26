package com.factoryerp.sync;

import com.fasterxml.jackson.databind.JsonNode;

import java.time.Instant;
import java.util.UUID;

public record SyncEventEnvelope(
        UUID eventId,
        long sequenceId,
        String schemaName,
        String tableName,
        String operation,
        JsonNode primaryKey,
        JsonNode rowData,
        Instant createdAt
) {}
