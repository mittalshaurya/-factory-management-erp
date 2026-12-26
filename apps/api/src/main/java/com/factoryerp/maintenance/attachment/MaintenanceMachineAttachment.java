package com.factoryerp.maintenance.attachment;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "maintenance_machine_attachments")
public class MaintenanceMachineAttachment {
    @Id
    private UUID id;
    @Column(name = "machine_id", nullable = false)
    private UUID machineId;
    @Column(name = "breakdown_id")
    private UUID breakdownId;
    @Column(name = "storage_object_key", nullable = false, length = 200, unique = true)
    private String storageObjectKey;
    @Column(name = "original_filename", nullable = false, length = 255)
    private String originalFilename;
    @Column(name = "detected_media_type", nullable = false, length = 160)
    private String detectedMediaType;
    @Column(name = "size_bytes", nullable = false)
    private long sizeBytes;
    @Column(name = "sha256_checksum", nullable = false, length = 64, columnDefinition = "char(64)")
    private String sha256Checksum;
    @Column(name = "uploader_account_id", nullable = false)
    private UUID uploaderAccountId;
    @Column(name = "uploaded_at", nullable = false)
    private Instant uploadedAt;
    @Column(name = "encryption_key_version", nullable = false, length = 80)
    private String encryptionKeyVersion;
    @Column(name = "archived_at")
    private Instant archivedAt;
    @Column(name = "archived_by_account_id")
    private UUID archivedByAccountId;

    protected MaintenanceMachineAttachment() {}

    public MaintenanceMachineAttachment(UUID machineId, UUID breakdownId, String storageObjectKey,
                                        String originalFilename, String detectedMediaType, long sizeBytes,
                                        String sha256Checksum, UUID uploaderAccountId,
                                        String encryptionKeyVersion) {
        this.id = UUID.randomUUID();
        this.machineId = machineId;
        this.breakdownId = breakdownId;
        this.storageObjectKey = storageObjectKey;
        this.originalFilename = originalFilename;
        this.detectedMediaType = detectedMediaType;
        this.sizeBytes = sizeBytes;
        this.sha256Checksum = sha256Checksum;
        this.uploaderAccountId = uploaderAccountId;
        this.uploadedAt = Instant.now();
        this.encryptionKeyVersion = encryptionKeyVersion;
    }

    public void rotateEncryptedObject(String newStorageObjectKey, String newKeyVersion) {
        if (newStorageObjectKey == null || newStorageObjectKey.isBlank()
                || newKeyVersion == null || newKeyVersion.isBlank()) {
            throw new IllegalArgumentException("New encrypted object key and key version are required.");
        }
        this.storageObjectKey = newStorageObjectKey;
        this.encryptionKeyVersion = newKeyVersion;
    }

    public void archive(UUID actorId, Instant archivedAt) {
        if (actorId == null || archivedAt == null) throw new IllegalArgumentException("Archive actor and time are required.");
        if (this.archivedAt != null) throw new IllegalStateException("Attachment is already archived.");
        this.archivedAt = archivedAt;
        this.archivedByAccountId = actorId;
    }

    public UUID getId() { return id; }
    public UUID getMachineId() { return machineId; }
    public UUID getBreakdownId() { return breakdownId; }
    public String getStorageObjectKey() { return storageObjectKey; }
    public String getOriginalFilename() { return originalFilename; }
    public String getDetectedMediaType() { return detectedMediaType; }
    public long getSizeBytes() { return sizeBytes; }
    public String getSha256Checksum() { return sha256Checksum; }
    public UUID getUploaderAccountId() { return uploaderAccountId; }
    public Instant getUploadedAt() { return uploadedAt; }
    public String getEncryptionKeyVersion() { return encryptionKeyVersion; }
    public Instant getArchivedAt() { return archivedAt; }
    public UUID getArchivedByAccountId() { return archivedByAccountId; }
}
