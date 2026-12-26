package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.Set;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class AttachmentReplicaSyncTest {
    @TempDir Path root;

    @Test
    void copiesEncryptedObjectsVerifiesAndIsIdempotent() throws Exception {
        Path source = Files.createDirectory(root.resolve("source"));
        Path replica = Files.createDirectory(root.resolve("replica"));
        setPrivate(source);
        setPrivate(replica);
        String filename = UUID.randomUUID() + ".enc";
        byte[] encryptedBytes = new byte[32];
        java.util.Arrays.fill(encryptedBytes, (byte) 9);
        Files.write(source.resolve(filename), encryptedBytes);
        setPrivateFile(source.resolve(filename));

        var first = AttachmentReplicaSync.replicate(source, replica);
        var second = AttachmentReplicaSync.replicate(source, replica);

        assertEquals(1, first.copied());
        assertEquals(0, first.alreadyPresent());
        assertEquals(0, second.copied());
        assertEquals(1, second.alreadyPresent());
        assertArrayEquals(encryptedBytes, Files.readAllBytes(replica.resolve(filename)));
        assertTrue(Files.exists(source.resolve(filename)));
    }

    @Test
    void refusesToOverwriteDifferentReplicaContent() throws Exception {
        Path source = Files.createDirectory(root.resolve("source"));
        Path replica = Files.createDirectory(root.resolve("replica"));
        setPrivate(source);
        setPrivate(replica);
        String filename = UUID.randomUUID() + ".enc";
        byte[] sourceBytes = new byte[32];
        byte[] replicaBytes = new byte[32];
        java.util.Arrays.fill(sourceBytes, (byte) 1);
        java.util.Arrays.fill(replicaBytes, (byte) 2);
        Files.write(source.resolve(filename), sourceBytes);
        Files.write(replica.resolve(filename), replicaBytes);
        setPrivateFile(source.resolve(filename));
        setPrivateFile(replica.resolve(filename));

        assertThrows(IllegalStateException.class, () -> AttachmentReplicaSync.replicate(source, replica));
        assertArrayEquals(replicaBytes, Files.readAllBytes(replica.resolve(filename)));
    }

    @Test
    void rejectsOverlappingDirectories() throws Exception {
        Path source = Files.createDirectory(root.resolve("source"));
        Path replica = Files.createDirectory(source.resolve("replica"));
        setPrivate(source);
        setPrivate(replica);

        assertThrows(IllegalArgumentException.class, () -> AttachmentReplicaSync.replicate(source, replica));
    }

    private static void setPrivateFile(Path file) throws Exception {
        try {
            Files.setPosixFilePermissions(file, Set.of(PosixFilePermission.OWNER_READ));
        } catch (UnsupportedOperationException ignored) {
            // Non-POSIX systems use their native ACLs.
        }
    }

    private static void setPrivate(Path directory) throws Exception {
        try {
            Files.setPosixFilePermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        } catch (UnsupportedOperationException ignored) {
            // Non-POSIX systems use their native ACLs.
        }
    }
}
