package com.factoryerp.sync;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.nio.file.attribute.FileAttribute;
import java.nio.file.attribute.PosixFilePermission;
import java.nio.file.attribute.PosixFilePermissions;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Set;
import java.util.UUID;

@Service
public class SyncAttachmentReceiverService {
    private final Path storageDirectory;
    private final long maximumBytes;

    public SyncAttachmentReceiverService(
            @Value("${erp.sync.inbound.attachment-storage-directory:}") String storageDirectory,
            @Value("${erp.attachments.max-bytes:15728640}") long maximumBytes) {
        this.storageDirectory = storageDirectory == null || storageDirectory.isBlank()
                ? null : Path.of(storageDirectory).toAbsolutePath().normalize();
        this.maximumBytes = maximumBytes;
    }

    public StoreResult store(String objectKey, InputStream encryptedContent, String expectedSha256)
            throws IOException {
        UUID parsed;
        try {
            parsed = UUID.fromString(objectKey);
        } catch (RuntimeException exception) {
            throw new IllegalArgumentException("Invalid encrypted attachment object key.");
        }
        if (!parsed.toString().equalsIgnoreCase(objectKey) || encryptedContent == null
                || expectedSha256 == null || !expectedSha256.matches("(?i)^[0-9a-f]{64}$")) {
            throw new IllegalArgumentException("Encrypted attachment object envelope is invalid.");
        }
        if (storageDirectory == null || Files.isSymbolicLink(storageDirectory)
                || !Files.isDirectory(storageDirectory, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalStateException("Inbound attachment storage directory is not provisioned.");
        }
        verifyOwnerOnlyDirectory(storageDirectory);
        Path target = storageDirectory.resolve(parsed + ".enc");
        boolean targetExists = Files.exists(target, LinkOption.NOFOLLOW_LINKS);
        if (targetExists) {
            if (Files.isSymbolicLink(target) || !Files.isRegularFile(target, LinkOption.NOFOLLOW_LINKS)
                    || Files.size(target) <= 28 || Files.size(target) > maximumBytes + 28) {
                throw new IllegalStateException("An unsafe attachment object already exists at the replica.");
            }
            verifyOwnerOnlyFile(target);
        }
        byte[] expectedDigest = HexFormat.of().parseHex(expectedSha256);
        Path temporary = createOwnerOnlyTemp(storageDirectory);
        try {
            MessageDigest digest = sha256Digest();
            long total = 0;
            try (InputStream input = encryptedContent;
                 FileChannel output = FileChannel.open(temporary, StandardOpenOption.WRITE,
                         StandardOpenOption.TRUNCATE_EXISTING)) {
                byte[] buffer = new byte[64 * 1024];
                int read;
                try {
                    while ((read = input.read(buffer)) != -1) {
                        total += read;
                        if (total > maximumBytes + 28) {
                            throw new IllegalArgumentException("Encrypted attachment object exceeds its size limit.");
                        }
                        digest.update(buffer, 0, read);
                        ByteBuffer chunk = ByteBuffer.wrap(buffer, 0, read);
                        while (chunk.hasRemaining()) output.write(chunk);
                    }
                    output.force(true);
                } finally {
                    java.util.Arrays.fill(buffer, (byte) 0);
                }
            }
            if (total <= 28 || !MessageDigest.isEqual(digest.digest(), expectedDigest)) {
                throw new IllegalArgumentException("Encrypted attachment checksum or size verification failed.");
            }
            if (targetExists) {
                if (!MessageDigest.isEqual(sha256(target), expectedDigest)) {
                    throw new IllegalStateException("A conflicting attachment object already exists at the replica.");
                }
                return new StoreResult(false, expectedSha256);
            }
            try {
                Files.move(temporary, target);
            } catch (java.nio.file.FileAlreadyExistsException exception) {
                if (Files.isSymbolicLink(target) || !Files.isRegularFile(target, LinkOption.NOFOLLOW_LINKS)
                        || Files.size(target) <= 28 || Files.size(target) > maximumBytes + 28) {
                    throw new IllegalStateException("An unsafe attachment object was concurrently created.", exception);
                }
                verifyOwnerOnlyFile(target);
                if (!MessageDigest.isEqual(sha256(target), expectedDigest)) {
                    throw new IllegalStateException("A conflicting attachment object was concurrently created.", exception);
                }
                return new StoreResult(false, expectedSha256);
            }
            forceDirectoryBestEffort(storageDirectory);
            return new StoreResult(true, expectedSha256);
        } finally {
            Files.deleteIfExists(temporary);
        }
    }

    private static Path createOwnerOnlyTemp(Path directory) throws IOException {
        try {
            FileAttribute<Set<PosixFilePermission>> permissions = PosixFilePermissions.asFileAttribute(
                    Set.of(PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE));
            return Files.createTempFile(directory, ".erp-sync-attachment-", ".tmp", permissions);
        } catch (UnsupportedOperationException exception) {
            return Files.createTempFile(directory, ".erp-sync-attachment-", ".tmp");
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
                throw new IllegalStateException("Replica attachment directory must be owner-only.");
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
                throw new IllegalStateException("Replica attachment file must be owner-only.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must enforce equivalent restrictive OS ACLs.
        }
    }

    private static void forceDirectoryBestEffort(Path directory) {
        try (FileChannel channel = FileChannel.open(directory, StandardOpenOption.READ)) {
            channel.force(true);
        } catch (IOException | UnsupportedOperationException ignored) {
            // Some operating systems do not permit opening directories as channels.
        }
    }

    private static MessageDigest sha256Digest() {
        try {
            return MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable.", exception);
        }
    }

    private static byte[] sha256(Path path) throws IOException {
        MessageDigest digest = sha256Digest();
        try (InputStream input = Files.newInputStream(path)) {
            byte[] buffer = new byte[64 * 1024];
            int read;
            while ((read = input.read(buffer)) != -1) digest.update(buffer, 0, read);
            java.util.Arrays.fill(buffer, (byte) 0);
        }
        return digest.digest();
    }

    public record StoreResult(boolean copied, String sha256) {}
}
