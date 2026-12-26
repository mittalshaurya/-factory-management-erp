package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

class AttachmentKeyProvisionerTest {
    @TempDir Path directory;

    @Test
    void createsOneVersioned32ByteKeyAndRefusesOverwrite() throws Exception {
        setPrivate(directory);
        AttachmentKeyProvisioner.main(new String[]{directory.toString(), "v1"});
        Path keyFile = directory.resolve("v1.key");

        assertTrue(Files.isRegularFile(keyFile));
        assertEquals(32, Files.size(keyFile));
        byte[] original = Files.readAllBytes(keyFile);
        assertThrows(java.nio.file.FileAlreadyExistsException.class,
                () -> AttachmentKeyProvisioner.main(new String[]{directory.toString(), "v1"}));
        assertArrayEquals(original, Files.readAllBytes(keyFile));
        setPrivateFile(keyFile);
    }

    @Test
    void rejectsInvalidVersionAndMissingDirectory() {
        assertThrows(IllegalArgumentException.class,
                () -> AttachmentKeyProvisioner.main(new String[]{directory.toString(), "../bad"}));
        assertThrows(IllegalArgumentException.class,
                () -> AttachmentKeyProvisioner.main(new String[]{directory.resolve("missing").toString(), "v2"}));
    }

    private static void setPrivate(Path path) throws Exception {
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
