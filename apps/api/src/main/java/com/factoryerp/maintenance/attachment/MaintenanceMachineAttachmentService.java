package com.factoryerp.maintenance.attachment;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRecord;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.nio.file.attribute.PosixFilePermission;
import java.nio.file.attribute.PosixFilePermissions;
import java.nio.file.attribute.FileAttribute;
import java.util.Set;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class MaintenanceMachineAttachmentService {
    private final MachineRegistryLookup machines;
    private final MaintenanceBreakdownRepository breakdowns;
    private final MaintenanceMachineAttachmentRepository attachments;
    private final AttachmentContentTypeDetector contentTypes;
    private final AttachmentEncryptionService encryption;
    private final AuditService audit;
    private final String storageDirectory;
    private final String activeKeyVersion;
    private final long maxBytes;

    public MaintenanceMachineAttachmentService(
            MachineRegistryLookup machines,
            MaintenanceBreakdownRepository breakdowns,
            MaintenanceMachineAttachmentRepository attachments,
            AttachmentContentTypeDetector contentTypes,
            AttachmentEncryptionService encryption,
            AuditService audit,
            @Value("${erp.attachments.storage-directory:}") String storageDirectory,
            @Value("${erp.attachments.active-key-version:v1}") String activeKeyVersion,
            @Value("${erp.attachments.max-bytes:15728640}") long maxBytes) {
        this.machines = machines;
        this.breakdowns = breakdowns;
        this.attachments = attachments;
        this.contentTypes = contentTypes;
        this.encryption = encryption;
        this.audit = audit;
        this.storageDirectory = storageDirectory == null ? "" : storageDirectory.strip();
        this.activeKeyVersion = activeKeyVersion;
        this.maxBytes = maxBytes;
    }

    @Transactional
    public AttachmentView upload(UUID machineId, UUID breakdownId, MultipartFile file, UUID actorId) {
        machines.findById(machineId).orElseThrow(() -> new NotFoundException("Machine not found."));
        if (actorId == null) throw new IllegalArgumentException("Authenticated uploader is required.");
        if (maxBytes < 1 || file == null || file.isEmpty() || file.getSize() > maxBytes) {
            throw new IllegalArgumentException("Attachment must be non-empty and within the configured size limit.");
        }
        if (breakdownId != null) {
            MaintenanceBreakdownRecord breakdown = breakdowns.findById(breakdownId)
                    .orElseThrow(() -> new NotFoundException("Maintenance breakdown not found."));
            if (!machineId.equals(breakdown.getMachineId())) {
                throw new ConflictException("The selected breakdown does not belong to this machine.");
            }
        }

        byte[] plaintext;
        try {
            plaintext = file.getBytes().clone();
        } catch (IOException exception) {
            throw new IllegalStateException("Attachment upload could not be read.", exception);
        }
        if (plaintext.length == 0 || plaintext.length > maxBytes) {
            java.util.Arrays.fill(plaintext, (byte) 0);
            throw new IllegalArgumentException("Attachment must be non-empty and within the configured size limit.");
        }

        String mediaType;
        String filename;
        String checksum;
        String objectKey;
        Path objectPath;
        AttachmentEncryptionService.EncryptedAttachment encrypted;
        long sizeBytes = plaintext.length;
        try {
            mediaType = contentTypes.detect(plaintext);
            filename = safeFilename(file.getOriginalFilename());
            checksum = sha256(plaintext);
            objectKey = UUID.randomUUID().toString();
            objectPath = objectPath(objectKey);
            encrypted = encryption.encrypt(machineId, objectKey, activeKeyVersion, plaintext);
        } finally {
            java.util.Arrays.fill(plaintext, (byte) 0);
        }

        try {
            writeEncryptedObject(objectPath, encrypted.payload());
        } finally {
            encrypted.destroy();
        }
        registerRollbackCleanup(objectPath);
        try {
            MaintenanceMachineAttachment saved = attachments.saveAndFlush(new MaintenanceMachineAttachment(
                    machineId, breakdownId, objectKey, filename, mediaType, sizeBytes,
                    checksum, actorId, encrypted.keyVersion()));
            Map<String, Object> after = new LinkedHashMap<>();
            after.put("machineId", machineId.toString());
            after.put("breakdownId", breakdownId == null ? null : breakdownId.toString());
            after.put("storageObjectKey", objectKey);
            after.put("originalFilename", filename);
            after.put("detectedMediaType", mediaType);
            after.put("sizeBytes", sizeBytes);
            after.put("sha256Checksum", checksum);
            after.put("encryptionKeyVersion", encrypted.keyVersion());
            audit.record(actorId, "MAINTENANCE_MACHINE_ATTACHMENT_UPLOADED",
                    "MAINTENANCE_MACHINE_ATTACHMENT", saved.getId(), "Machine attachment uploaded", null, after);
            return view(saved);
        } catch (RuntimeException exception) {
            deleteQuietly(objectPath);
            throw exception;
        }
    }

    @Transactional
    public AttachmentView archive(UUID machineId, UUID attachmentId, UUID actorId) {
        if (actorId == null) throw new IllegalArgumentException("Authenticated archiving user is required.");
        MaintenanceMachineAttachment attachment = attachments
                 .findActiveByIdAndMachineIdForUpdate(attachmentId, machineId)
                .orElseThrow(() -> new NotFoundException("Machine attachment not found."));
        attachment.archive(actorId, java.time.Instant.now());
        Map<String, Object> after = new LinkedHashMap<>();
        after.put("machineId", machineId.toString());
        after.put("storageObjectKey", attachment.getStorageObjectKey());
        after.put("archivedAt", attachment.getArchivedAt().toString());
        audit.record(actorId, "MAINTENANCE_MACHINE_ATTACHMENT_ARCHIVED",
                "MAINTENANCE_MACHINE_ATTACHMENT", attachment.getId(),
                "Machine attachment archived; encrypted object retained", null, after);
        return view(attachment);
    }

    /**
     * Re-encrypts one attachment using copy-on-write. The old encrypted object is
     * deliberately retained for backup-window recovery; only the metadata pointer
     * changes in the current database transaction.
     */
    @Transactional
    public AttachmentView rotateEncryptionKey(UUID attachmentId, String targetKeyVersion, UUID actorId) {
        if (actorId == null) throw new IllegalArgumentException("Authenticated key-rotation actor is required.");
        if (targetKeyVersion == null || targetKeyVersion.isBlank()) {
            throw new IllegalArgumentException("Target attachment key version is required.");
        }
        MaintenanceMachineAttachment attachment = attachments.findByIdForUpdate(attachmentId)
                .orElseThrow(() -> new NotFoundException("Machine attachment not found."));
        if (targetKeyVersion.equals(attachment.getEncryptionKeyVersion())) {
            throw new IllegalArgumentException("Attachment already uses the requested key version.");
        }

        Path oldPath = objectPath(attachment.getStorageObjectKey());
        byte[] oldCiphertext;
        try {
            if (Files.isSymbolicLink(oldPath) || !Files.isRegularFile(oldPath, LinkOption.NOFOLLOW_LINKS)
                    || Files.size(oldPath) > maxBytes + 28) {
                throw new IllegalStateException("Attachment storage object is unavailable or unsafe.");
            }
            oldCiphertext = Files.readAllBytes(oldPath);
        } catch (IOException exception) {
            throw new NotFoundException("Machine attachment file is unavailable.");
        }

        byte[] plaintext;
        AttachmentEncryptionService.EncryptedAttachment oldEnvelope =
                new AttachmentEncryptionService.EncryptedAttachment(
                        attachment.getEncryptionKeyVersion(), oldCiphertext);
        try {
            plaintext = encryption.decrypt(attachment.getMachineId(), attachment.getStorageObjectKey(), oldEnvelope);
        } finally {
            oldEnvelope.destroy();
            java.util.Arrays.fill(oldCiphertext, (byte) 0);
        }
        try {
            if (plaintext.length != attachment.getSizeBytes()
                    || !MessageDigest.isEqual(HexFormat.of().parseHex(attachment.getSha256Checksum()),
                    MessageDigestHolder.sha256(plaintext))) {
                throw new IllegalStateException("Attachment integrity check failed before key rotation.");
            }

            String oldObjectKey = attachment.getStorageObjectKey();
            String oldVersion = attachment.getEncryptionKeyVersion();
            String newObjectKey = UUID.randomUUID().toString();
            Path newPath = objectPath(newObjectKey);
            AttachmentEncryptionService.EncryptedAttachment newEnvelope =
                    encryption.encrypt(attachment.getMachineId(), newObjectKey, targetKeyVersion, plaintext);
            try {
                writeEncryptedObject(newPath, newEnvelope.payload());
            } finally {
                newEnvelope.destroy();
            }
            registerRollbackCleanup(newPath);

            attachment.rotateEncryptedObject(newObjectKey, targetKeyVersion);
            Map<String, Object> before = new LinkedHashMap<>();
            before.put("storageObjectKey", oldObjectKey);
            before.put("encryptionKeyVersion", oldVersion);
            Map<String, Object> after = new LinkedHashMap<>();
            after.put("storageObjectKey", newObjectKey);
            after.put("encryptionKeyVersion", targetKeyVersion);
            after.put("previousObjectRetained", true);
            audit.record(actorId, "MAINTENANCE_MACHINE_ATTACHMENT_KEY_ROTATED",
                    "MAINTENANCE_MACHINE_ATTACHMENT", attachment.getId(),
                    "Attachment re-encrypted; prior encrypted object retained", before, after);
            return view(attachment);
        } finally {
            java.util.Arrays.fill(plaintext, (byte) 0);
        }
    }

    @Transactional(readOnly = true)
    public List<AttachmentView> list(UUID machineId) {
        machines.findById(machineId).orElseThrow(() -> new NotFoundException("Machine not found."));
        return attachments.findAllByMachineIdAndArchivedAtIsNullOrderByUploadedAtDescIdDesc(machineId)
                .stream().map(MaintenanceMachineAttachmentService::view).toList();
    }

    @Transactional(readOnly = true)
    public DownloadedAttachment download(UUID machineId, UUID attachmentId) {
        MaintenanceMachineAttachment attachment = attachments
                .findByIdAndMachineIdAndArchivedAtIsNull(attachmentId, machineId)
                .orElseThrow(() -> new NotFoundException("Machine attachment not found."));
        Path path = objectPath(attachment.getStorageObjectKey());
        try {
            if (Files.isSymbolicLink(path) || !Files.isRegularFile(path, LinkOption.NOFOLLOW_LINKS)
                    || Files.size(path) > maxBytes + 28) {
                throw new IllegalStateException("Attachment storage object is unavailable or unsafe.");
            }
            byte[] encryptedBytes = Files.readAllBytes(path);
            byte[] plaintext;
            AttachmentEncryptionService.EncryptedAttachment envelope =
                    new AttachmentEncryptionService.EncryptedAttachment(
                            attachment.getEncryptionKeyVersion(), encryptedBytes);
            try {
                plaintext = encryption.decrypt(machineId, attachment.getStorageObjectKey(), envelope);
            } finally {
                envelope.destroy();
                java.util.Arrays.fill(encryptedBytes, (byte) 0);
            }
            if (plaintext.length != attachment.getSizeBytes()
                    || !MessageDigest.isEqual(HexFormat.of().parseHex(attachment.getSha256Checksum()),
                    MessageDigestHolder.sha256(plaintext))) {
                java.util.Arrays.fill(plaintext, (byte) 0);
                throw new IllegalStateException("Attachment integrity check failed.");
            }
            DownloadedAttachment result = new DownloadedAttachment(view(attachment), plaintext);
            java.util.Arrays.fill(plaintext, (byte) 0);
            return result;
        } catch (IOException exception) {
            throw new NotFoundException("Machine attachment file is unavailable.");
        }
    }

    private Path objectPath(String objectKey) {
        if (storageDirectory.isBlank()) {
            throw new IllegalStateException("Attachment storage directory is not configured.");
        }
        if (objectKey == null || !objectKey.matches("[0-9a-fA-F-]{36}")) {
            throw new IllegalArgumentException("Attachment storage key is invalid.");
        }
        Path root = Path.of(storageDirectory).toAbsolutePath().normalize();
        if (Files.isSymbolicLink(root) || !Files.isDirectory(root, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalStateException("Attachment storage directory is unavailable or unsafe.");
        }
        verifyStorageDirectoryPermissions(root);
        try {
            if (!UUID.fromString(objectKey).toString().equalsIgnoreCase(objectKey)) {
                throw new IllegalArgumentException("Attachment storage key is invalid.");
            }
        } catch (IllegalArgumentException exception) {
            throw new IllegalArgumentException("Attachment storage key is invalid.", exception);
        }
        Path path = root.resolve(objectKey + ".enc").normalize();
        if (!path.startsWith(root)) throw new IllegalArgumentException("Attachment storage key is invalid.");
        return path;
    }

    private static void verifyStorageDirectoryPermissions(Path root) {
        try {
            var permissions = Files.getPosixFilePermissions(root, LinkOption.NOFOLLOW_LINKS);
            if (permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))
                    || !permissions.contains(java.nio.file.attribute.PosixFilePermission.OWNER_READ)
                    || !permissions.contains(java.nio.file.attribute.PosixFilePermission.OWNER_WRITE)
                    || !permissions.contains(java.nio.file.attribute.PosixFilePermission.OWNER_EXECUTE)) {
                throw new IllegalStateException("Attachment storage directory permissions must be owner-only.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must protect the storage directory with equivalent OS ACLs.
        } catch (IOException exception) {
            throw new IllegalStateException("Attachment storage directory permissions could not be verified.", exception);
        }
    }

    private static void writeEncryptedObject(Path path, byte[] bytes) {
        boolean created = false;
        try {
            createOwnerOnlyObjectFile(path);
            created = true;
            try (FileChannel channel = FileChannel.open(path, StandardOpenOption.WRITE)) {
                ByteBuffer buffer = ByteBuffer.wrap(bytes);
                while (buffer.hasRemaining()) channel.write(buffer);
                channel.force(true);
            }
        } catch (IOException exception) {
            if (created) deleteQuietly(path);
            throw new IllegalStateException("Encrypted attachment could not be stored.", exception);
        } finally {
            java.util.Arrays.fill(bytes, (byte) 0);
        }
    }

    private static void createOwnerOnlyObjectFile(Path path) throws IOException {
        Set<PosixFilePermission> permissions = Set.of(
                PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE);
        try {
            FileAttribute<Set<PosixFilePermission>> attribute = PosixFilePermissions.asFileAttribute(permissions);
            Files.createFile(path, attribute);
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must enforce equivalent restrictive ACLs on the storage directory.
            Files.createFile(path);
        }
    }

    private static void registerRollbackCleanup(Path path) {
        if (!TransactionSynchronizationManager.isSynchronizationActive()) {
            deleteQuietly(path);
            throw new IllegalStateException("Attachment storage requires an active database transaction.");
        }
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override public void afterCompletion(int status) {
                if (status != STATUS_COMMITTED) deleteQuietly(path);
            }
        });
    }

    private static String safeFilename(String supplied) {
        if (supplied == null || supplied.isBlank()) throw new IllegalArgumentException("Original filename is required.");
        String name = supplied.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1).replaceAll("[\\p{Cntrl}]", "").strip();
        if (name.isBlank()) throw new IllegalArgumentException("Original filename is invalid.");
        if (name.length() > 255) name = name.substring(name.length() - 255);
        return name;
    }

    private static String sha256(byte[] content) {
        return HexFormat.of().formatHex(MessageDigestHolder.sha256(content));
    }

    private static void deleteQuietly(Path path) {
        try { Files.deleteIfExists(path); } catch (IOException ignored) { }
    }

    private static AttachmentView view(MaintenanceMachineAttachment attachment) {
        return new AttachmentView(attachment.getId(), attachment.getMachineId(), attachment.getBreakdownId(),
                attachment.getOriginalFilename(), attachment.getDetectedMediaType(), attachment.getSizeBytes(),
                attachment.getSha256Checksum(), attachment.getUploaderAccountId(), attachment.getUploadedAt(),
                attachment.getEncryptionKeyVersion(), attachment.getArchivedAt(), attachment.getArchivedByAccountId());
    }

    private static final class MessageDigestHolder {
        private static byte[] sha256(byte[] content) {
            try { return MessageDigest.getInstance("SHA-256").digest(content); }
            catch (NoSuchAlgorithmException exception) { throw new IllegalStateException("SHA-256 is unavailable.", exception); }
        }
    }

    public record AttachmentView(UUID id, UUID machineId, UUID breakdownId, String originalFilename,
                                 String detectedMediaType, long sizeBytes, String sha256Checksum,
                                 UUID uploaderAccountId, java.time.Instant uploadedAt,
                                 String encryptionKeyVersion, java.time.Instant archivedAt,
                                 UUID archivedByAccountId) {}
    public record DownloadedAttachment(AttachmentView metadata, byte[] content) {
        public DownloadedAttachment { content = content.clone(); }
        @Override public byte[] content() { return content.clone(); }
        public void destroy() { java.util.Arrays.fill(content, (byte) 0); }
    }
}
