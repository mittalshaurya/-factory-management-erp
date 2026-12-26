package com.factoryerp.sync;

import com.fasterxml.jackson.databind.JsonNode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.time.Duration;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Component
@ConditionalOnProperty(prefix = "erp.sync.outbound", name = "enabled", havingValue = "true")
public class SyncOutboxWorker {
    private static final Logger log = LoggerFactory.getLogger(SyncOutboxWorker.class);
    private static final String EVENTS_PATH = "/internal/sync/v1/events";
    private static final String ATTACHMENTS_PATH = "/internal/sync/v1/attachments/";
    private final SyncOutboxRepository outbox;
    private final RestClient client;
    private final URI remoteBase;
    private final String token;
    private final UUID sourceNodeId;
    private final Path attachmentDirectory;
    private final int batchSize;
    private final long maximumAttachmentBytes;

    public SyncOutboxWorker(
            SyncOutboxRepository outbox,
            RestClient.Builder clientBuilder,
            @Value("${erp.sync.outbound.remote-base-url:}") String remoteBaseUrl,
            @Value("${erp.sync.shared-token:}") String token,
            @Value("${erp.sync.node-id:}") String sourceNodeId,
            @Value("${erp.attachments.storage-directory:}") String attachmentDirectory,
            @Value("${erp.sync.outbound.batch-size:50}") int batchSize,
            @Value("${erp.attachments.max-bytes:15728640}") long maximumAttachmentBytes,
            @Value("${erp.sync.replica.read-only:false}") boolean replicaReadOnly,
            @Value("${erp.sync.inbound.enabled:false}") boolean inboundEnabled) {
        this.outbox = outbox;
        HttpClient httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(10))
                .followRedirects(HttpClient.Redirect.NEVER)
                .build();
        JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(httpClient);
        requestFactory.setReadTimeout(Duration.ofSeconds(60));
        this.client = clientBuilder.requestFactory(requestFactory).build();
        this.token = token == null ? "" : token;
        this.batchSize = Math.max(1, Math.min(100, batchSize));
        this.maximumAttachmentBytes = maximumAttachmentBytes;
        try {
            this.remoteBase = URI.create(remoteBaseUrl);
            this.sourceNodeId = UUID.fromString(sourceNodeId);
        } catch (RuntimeException exception) {
            throw new IllegalStateException("ERP outbound sync requires a valid HTTPS URL and stable node UUID.");
        }
        if (!"https".equalsIgnoreCase(this.remoteBase.getScheme())
                || this.remoteBase.getHost() == null || this.remoteBase.getQuery() != null
                || this.remoteBase.getFragment() != null || this.remoteBase.getUserInfo() != null
                || (this.remoteBase.getPath() != null && !this.remoteBase.getPath().isEmpty()
                    && !"/".equals(this.remoteBase.getPath()))
                || this.token.length() < 32 || replicaReadOnly || inboundEnabled
                || outbox.isReplicaReadOnly()) {
            throw new IllegalStateException("ERP outbound sync requires the factory primary: HTTPS origin, strong shared token, inbound disabled and replica read-only mode disabled.");
        }
        this.attachmentDirectory = attachmentDirectory == null || attachmentDirectory.isBlank()
                ? null : Path.of(attachmentDirectory).toAbsolutePath().normalize();
    }

    @Scheduled(fixedDelayString = "${erp.sync.outbound.poll-interval-ms:1000}")
    public void dispatchPendingEvents() {
        UUID leaseToken = UUID.randomUUID();
        List<SyncOutboxEvent> batch = outbox.claimBatch(batchSize, 600, leaseToken);
        if (batch.isEmpty()) {
            outbox.releaseLease(leaseToken);
            return;
        }
        List<UUID> eventIds = batch.stream().map(SyncOutboxEvent::eventId).toList();
        try {
            for (SyncOutboxEvent event : batch) {
                outbox.renewLease(leaseToken, eventIds, 600);
                replicateAttachmentIfRequired(event);
            }
            outbox.renewLease(leaseToken, eventIds, 600);
            SyncBatchRequest request = new SyncBatchRequest(sourceNodeId,
                    batch.stream().map(SyncOutboxEvent::envelope).toList());
            SyncBatchAck acknowledgement = client.post()
                    .uri(remoteBase.resolve(EVENTS_PATH))
                    .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(request)
                    .retrieve()
                    .body(SyncBatchAck.class);
            if (acknowledgement == null || acknowledgement.received() != batch.size()) {
                throw new IllegalStateException("REMOTE_ACK_MISMATCH");
            }
            outbox.markDelivered(eventIds);
        } catch (Exception exception) {
            long highestAttempt = batch.stream().mapToLong(SyncOutboxEvent::attemptCount).max().orElse(1);
            long retrySeconds = Math.min(300, 1L << Math.min(9, Math.max(0, highestAttempt - 1)));
            outbox.markFailed(eventIds, retrySeconds, exception.getClass().getSimpleName());
            log.warn("ERP replication batch of {} event(s) failed; retry scheduled in {} second(s).",
                    batch.size(), retrySeconds);
        } finally {
            outbox.releaseLease(leaseToken);
        }
    }

    private void replicateAttachmentIfRequired(SyncOutboxEvent event) throws IOException {
        if (!("maintenance_machine_attachments".equals(event.tableName()) || "erp_record_attachments".equals(event.tableName()))
                || !("I".equals(event.operation()) || "U".equals(event.operation()))
                || event.rowData() == null) return;
        JsonNode keyNode = event.rowData().get("storage_object_key");
        if (keyNode == null || !keyNode.isTextual()) {
            throw new IllegalStateException("ATTACHMENT_OBJECT_KEY_MISSING");
        }
        if (attachmentDirectory == null || Files.isSymbolicLink(attachmentDirectory)
                || !Files.isDirectory(attachmentDirectory, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalStateException("ATTACHMENT_STORAGE_DIRECTORY_UNAVAILABLE");
        }
        UUID objectKey;
        try {
            objectKey = UUID.fromString(keyNode.asText());
        } catch (RuntimeException exception) {
            throw new IllegalStateException("ATTACHMENT_OBJECT_KEY_INVALID");
        }
        verifyOwnerOnlyDirectory(attachmentDirectory);
        Path object = attachmentDirectory.resolve(objectKey + ".enc");
        if (Files.isSymbolicLink(object) || !Files.isRegularFile(object, LinkOption.NOFOLLOW_LINKS)
                || Files.size(object) <= 28 || Files.size(object) > maximumAttachmentBytes + 28) {
            throw new IllegalStateException("ATTACHMENT_OBJECT_UNAVAILABLE");
        }
        verifyOwnerOnlyFile(object);
        byte[] encrypted = Files.readAllBytes(object);
        try {
            String sha256 = HexFormat.of().formatHex(sha256(encrypted));
            client.put()
                    .uri(remoteBase.resolve(ATTACHMENTS_PATH + objectKey))
                    .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                    .header("X-Source-Node-ID", sourceNodeId.toString())
                    .header("X-Content-SHA256", sha256)
                    .contentType(MediaType.APPLICATION_OCTET_STREAM)
                    .body(encrypted)
                    .retrieve()
                    .toBodilessEntity();
        } finally {
            java.util.Arrays.fill(encrypted, (byte) 0);
        }
    }

    private static void verifyOwnerOnlyDirectory(Path directory) throws IOException {
        try {
            Set<PosixFilePermission> permissions = Files.getPosixFilePermissions(directory, LinkOption.NOFOLLOW_LINKS);
            if (!permissions.contains(PosixFilePermission.OWNER_READ)
                    || !permissions.contains(PosixFilePermission.OWNER_WRITE)
                    || !permissions.contains(PosixFilePermission.OWNER_EXECUTE)
                    || permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalStateException("ATTACHMENT_DIRECTORY_PERMISSIONS_UNSAFE");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must enforce equivalent restrictive OS ACLs.
        }
    }

    private static void verifyOwnerOnlyFile(Path file) throws IOException {
        try {
            Set<PosixFilePermission> permissions = Files.getPosixFilePermissions(file, LinkOption.NOFOLLOW_LINKS);
            if (!permissions.contains(PosixFilePermission.OWNER_READ)
                    || permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalStateException("ATTACHMENT_FILE_PERMISSIONS_UNSAFE");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must enforce equivalent restrictive OS ACLs.
        }
    }

    private static byte[] sha256(byte[] content) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(content);
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable.", exception);
        }
    }
}
