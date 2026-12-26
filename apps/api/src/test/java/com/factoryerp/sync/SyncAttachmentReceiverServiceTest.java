package com.factoryerp.sync;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.io.ByteArrayInputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.security.MessageDigest;
import java.util.HexFormat;
import java.util.Set;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class SyncAttachmentReceiverServiceTest {
    @TempDir Path directory;

    @Test
    void storesEncryptedObjectAndIsIdempotent() throws Exception {
        setPrivateDirectory(directory);
        byte[] encrypted = new byte[64];
        java.util.Arrays.fill(encrypted, (byte) 17);
        String checksum = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(encrypted));
        String objectKey = UUID.randomUUID().toString();
        SyncAttachmentReceiverService receiver =
                new SyncAttachmentReceiverService(directory.toString(), 1024);

        var first = receiver.store(objectKey, new ByteArrayInputStream(encrypted), checksum);
        var duplicate = receiver.store(objectKey, new ByteArrayInputStream(encrypted), checksum);

        assertTrue(first.copied());
        assertFalse(duplicate.copied());
        assertArrayEquals(encrypted, Files.readAllBytes(directory.resolve(objectKey + ".enc")));
    }

    @Test
    void refusesConflictingExistingObjectAndBadChecksum() throws Exception {
        setPrivateDirectory(directory);
        String objectKey = UUID.randomUUID().toString();
        byte[] original = new byte[64];
        byte[] conflict = new byte[64];
        java.util.Arrays.fill(original, (byte) 1);
        java.util.Arrays.fill(conflict, (byte) 2);
        Files.write(directory.resolve(objectKey + ".enc"), original);
        setPrivateFile(directory.resolve(objectKey + ".enc"));
        SyncAttachmentReceiverService receiver =
                new SyncAttachmentReceiverService(directory.toString(), 1024);
        String checksum = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(conflict));

        assertThrows(IllegalStateException.class, () -> receiver.store(objectKey,
                new ByteArrayInputStream(conflict), checksum));
        assertThrows(IllegalArgumentException.class, () -> receiver.store(UUID.randomUUID().toString(),
                new ByteArrayInputStream(conflict), "0".repeat(64)));
        assertArrayEquals(original, Files.readAllBytes(directory.resolve(objectKey + ".enc")));
    }

    @Test
    void enforcesMaximumSizeWhileStreaming() throws Exception {
        setPrivateDirectory(directory);
        byte[] oversized = new byte[200];
        String checksum = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(oversized));
        SyncAttachmentReceiverService receiver =
                new SyncAttachmentReceiverService(directory.toString(), 100);

        assertThrows(IllegalArgumentException.class, () -> receiver.store(UUID.randomUUID().toString(),
                new ByteArrayInputStream(oversized), checksum));
        try (var files = Files.list(directory)) {
            assertEquals(0, files.count());
        }
    }

    private static void setPrivateDirectory(Path path) throws Exception {
        try {
            Files.setPosixFilePermissions(path, Set.of(PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        } catch (UnsupportedOperationException ignored) {}
    }
    private static void setPrivateFile(Path path) throws Exception {
        try {
            Files.setPosixFilePermissions(path, Set.of(PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE));
        } catch (UnsupportedOperationException ignored) {}
    }
}
