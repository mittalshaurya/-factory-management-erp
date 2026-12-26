package com.factoryerp.sync;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Comparator;
import java.util.UUID;

@Repository
public class SyncOutboxRepository {
    private final JdbcTemplate jdbc;
    private final ObjectMapper json;

    public SyncOutboxRepository(JdbcTemplate jdbc, ObjectMapper json) {
        this.jdbc = jdbc;
        this.json = json;
    }

    @Transactional
    public List<SyncOutboxEvent> claimBatch(int batchSize, int leaseSeconds, UUID leaseToken) {
        int leaseAcquired = jdbc.update("""
                UPDATE erp_sync_sender_lease
                   SET lease_token = ?, locked_until = clock_timestamp() + (? * INTERVAL '1 second')
                 WHERE lease_name = 'factory-outbound'
                   AND (locked_until IS NULL OR locked_until < clock_timestamp())
                """, leaseToken, leaseSeconds);
        if (leaseAcquired == 0) return List.of();

        String sql = """
                WITH picked AS (
                    SELECT sequence_id
                      FROM erp_sync_outbox
                     WHERE delivered_at IS NULL
                       AND next_attempt_at <= clock_timestamp()
                       AND (locked_until IS NULL OR locked_until < clock_timestamp())
                     ORDER BY sequence_id
                     LIMIT ?
                     FOR UPDATE SKIP LOCKED
                )
                UPDATE erp_sync_outbox AS event
                   SET locked_until = clock_timestamp() + (? * INTERVAL '1 second'),
                       attempt_count = event.attempt_count + 1
                  FROM picked
                 WHERE event.sequence_id = picked.sequence_id
                RETURNING event.event_id, event.sequence_id, event.schema_name, event.table_name,
                          event.operation, event.primary_key::text, event.row_data::text,
                          event.created_at, event.attempt_count
                """;
        return jdbc.query(sql, (rs, rowNum) -> map(rs), batchSize, leaseSeconds)
                .stream().sorted(Comparator.comparingLong(SyncOutboxEvent::sequenceId)).toList();
    }

    @Transactional
    public void renewLease(UUID leaseToken, List<UUID> eventIds, int leaseSeconds) {
        int renewed = jdbc.update("""
                UPDATE erp_sync_sender_lease
                   SET locked_until = clock_timestamp() + (? * INTERVAL '1 second')
                 WHERE lease_name = 'factory-outbound'
                   AND lease_token = ?
                   AND locked_until > clock_timestamp()
                """, leaseSeconds, leaseToken);
        if (renewed != 1) {
            throw new IllegalStateException("OUTBOUND_LEASE_LOST");
        }
        for (UUID eventId : eventIds) {
            int eventRenewed = jdbc.update("""
                    UPDATE erp_sync_outbox
                       SET locked_until = clock_timestamp() + (? * INTERVAL '1 second')
                     WHERE event_id = ? AND delivered_at IS NULL
                    """, leaseSeconds, eventId);
            if (eventRenewed != 1) throw new IllegalStateException("OUTBOX_EVENT_LEASE_LOST");
        }
    }

    @Transactional
    public void releaseLease(UUID leaseToken) {
        jdbc.update("""
                UPDATE erp_sync_sender_lease
                   SET lease_token = NULL, locked_until = NULL
                 WHERE lease_name = 'factory-outbound' AND lease_token = ?
                """, leaseToken);
    }

    @Transactional
    public void markDelivered(List<UUID> eventIds) {
        for (UUID eventId : eventIds) {
            jdbc.update("""
                    UPDATE erp_sync_outbox
                       SET delivered_at = clock_timestamp(), locked_until = NULL, last_error = NULL
                     WHERE event_id = ? AND delivered_at IS NULL
                    """, eventId);
        }
    }

    @Transactional
    public void markFailed(List<UUID> eventIds, long retryAfterSeconds, String safeErrorCode) {
        String safeError = safeErrorCode == null ? "DELIVERY_FAILED"
                : safeErrorCode.replaceAll("[^A-Za-z0-9_]", "_").substring(0,
                Math.min(120, safeErrorCode.replaceAll("[^A-Za-z0-9_]", "_").length()));
        for (UUID eventId : eventIds) {
            jdbc.update("""
                    UPDATE erp_sync_outbox
                       SET locked_until = NULL,
                           next_attempt_at = clock_timestamp() + (? * INTERVAL '1 second'),
                           last_error = ?
                     WHERE event_id = ? AND delivered_at IS NULL
                    """, retryAfterSeconds, safeError, eventId);
        }
    }

    private SyncOutboxEvent map(ResultSet rs) throws SQLException {
        try {
            JsonNode primaryKey = json.readTree(rs.getString("primary_key"));
            String rowDataText = rs.getString("row_data");
            JsonNode rowData = rowDataText == null ? null : json.readTree(rowDataText);
            Timestamp created = rs.getTimestamp("created_at");
            return new SyncOutboxEvent(
                    rs.getObject("event_id", UUID.class),
                    rs.getLong("sequence_id"),
                    rs.getString("schema_name"),
                    rs.getString("table_name"),
                    rs.getString("operation"),
                    primaryKey,
                    rowData,
                    created.toInstant(),
                    rs.getInt("attempt_count"));
        } catch (Exception exception) {
            throw new SQLException("Could not decode a queued ERP replication event.", exception);
        }
    }

    public boolean isReplicaReadOnly() {
        return Boolean.TRUE.equals(jdbc.queryForObject(
                "SELECT read_only FROM erp_sync_node_mode WHERE singleton = TRUE", Boolean.class));
    }

    public SyncQueueStatus status() {
        return jdbc.queryForObject("""
                SELECT COUNT(*) FILTER (WHERE delivered_at IS NULL) AS pending_count,
                       COUNT(*) FILTER (WHERE delivered_at IS NOT NULL) AS delivered_count,
                       MIN(created_at) FILTER (WHERE delivered_at IS NULL) AS oldest_pending_at,
                       MAX(delivered_at) AS last_delivered_at,
                       COALESCE(MAX(attempt_count) FILTER (WHERE delivered_at IS NULL), 0) AS highest_pending_attempts
                  FROM erp_sync_outbox
                """, (rs, rowNum) -> new SyncQueueStatus(
                rs.getLong("pending_count"),
                rs.getLong("delivered_count"),
                rs.getTimestamp("oldest_pending_at") == null ? null
                        : rs.getTimestamp("oldest_pending_at").toInstant(),
                rs.getTimestamp("last_delivered_at") == null ? null
                        : rs.getTimestamp("last_delivered_at").toInstant(),
                rs.getInt("highest_pending_attempts")));
    }

    public record SyncQueueStatus(long pendingCount, long deliveredCount,
                                  Instant oldestPendingAt, Instant lastDeliveredAt,
                                  int highestPendingAttempts) {}
}
