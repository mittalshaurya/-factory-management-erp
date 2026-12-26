package com.factoryerp.sync;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;

@RestController
@RequestMapping("/internal/sync/v1/status")
@ConditionalOnProperty(prefix = "erp.sync.status", name = "enabled", havingValue = "true")
public class SyncStatusController {
    private final SyncBearerTokenVerifier tokenVerifier;
    private final SyncOutboxRepository outbox;
    private final JdbcTemplate jdbc;

    public SyncStatusController(SyncBearerTokenVerifier tokenVerifier, SyncOutboxRepository outbox,
                                JdbcTemplate jdbc) {
        this.tokenVerifier = tokenVerifier;
        this.outbox = outbox;
        this.jdbc = jdbc;
        if (!tokenVerifier.isConfigured()) {
            throw new IllegalStateException("ERP sync status requires ERP_SYNC_SHARED_TOKEN.");
        }
    }

    @GetMapping
    public NodeSyncStatus status(
            @RequestHeader(value = "Authorization", required = false) String authorization) {
        if (!tokenVerifier.matches(authorization)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid replication credentials.");
        }
        InboundStatus inbound = jdbc.queryForObject("""
                SELECT COUNT(*) AS received_count,
                       COUNT(*) FILTER (WHERE applied_at IS NULL) AS awaiting_apply_count,
                       MAX(received_at) AS last_received_at,
                       MAX(applied_at) AS last_applied_at
                  FROM erp_sync_inbox
                """, (rs, rowNum) -> new InboundStatus(
                rs.getLong("received_count"),
                rs.getLong("awaiting_apply_count"),
                instant(rs.getTimestamp("last_received_at")),
                instant(rs.getTimestamp("last_applied_at"))));
        return new NodeSyncStatus(outbox.status(), inbound);
    }

    private static Instant instant(java.sql.Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toInstant();
    }

    public record InboundStatus(long receivedCount, long awaitingApplyCount,
                                Instant lastReceivedAt, Instant lastAppliedAt) {}
    public record NodeSyncStatus(SyncOutboxRepository.SyncQueueStatus outbound,
                                 InboundStatus inbound) {}
}
