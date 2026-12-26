package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import javax.crypto.SecretKey;
import java.nio.file.FileSystems;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.Arrays;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

class LocalFileAttachmentKeyProviderTest {
    @TempDir
    Path directory;

    @Test
    void loadsExactly32BytesFromOwnerOnlyVersionedKeyFile() throws Exception {
        assumePosix();
        byte[] expected = new byte[32];
        Arrays.fill(expected, (byte) 0x5A);
        Path keyFile = directory.resolve("v1.key");
        Files.write(keyFile, expected);
        setPermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        setPermissions(keyFile, Set.of(PosixFilePermission.OWNER_READ));

        SecretKey key = new LocalFileAttachmentKeyProvider(directory.toString()).keyForVersion("v1");

        assertEquals("AES", key.getAlgorithm());
        assertArrayEquals(expected, key.getEncoded());
    }

    @Test
    void rejectsKeyFilesWithIncorrectLength() throws Exception {
        assumePosix();
        Path keyFile = directory.resolve("v1.key");
        Files.write(keyFile, new byte[31]);
        setPermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        setPermissions(keyFile, Set.of(PosixFilePermission.OWNER_READ));

        assertThrows(IllegalStateException.class,
                () -> new LocalFileAttachmentKeyProvider(directory.toString()).keyForVersion("v1"));
    }

    @Test
    void rejectsGroupOrOtherAccessToKeyFiles() throws Exception {
        assumePosix();
        Path keyFile = directory.resolve("v1.key");
        Files.write(keyFile, new byte[32]);
        setPermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        setPermissions(keyFile, Set.of(PosixFilePermission.OWNER_READ, PosixFilePermission.GROUP_READ));

        assertThrows(IllegalStateException.class,
                () -> new LocalFileAttachmentKeyProvider(directory.toString()).keyForVersion("v1"));
    }

    @Test
    void rejectsSymbolicLinkKeyFilesAndInvalidVersions() throws Exception {
        assumePosix();
        Path target = directory.resolve("actual.key");
        Path link = directory.resolve("v1.key");
        Files.write(target, new byte[32]);
        setPermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        setPermissions(target, Set.of(PosixFilePermission.OWNER_READ));
        try {
            Files.createSymbolicLink(link, target.getFileName());
        } catch (UnsupportedOperationException | java.io.IOException exception) {
            assumeTrue(false, "Symbolic links are unavailable in this test environment.");
        }

        LocalFileAttachmentKeyProvider provider = new LocalFileAttachmentKeyProvider(directory.toString());
        assertThrows(IllegalStateException.class, () -> provider.keyForVersion("v1"));
        assertThrows(IllegalStateException.class, () -> provider.keyForVersion("../v1"));
    }

    private static void assumePosix() {
        assumeTrue(FileSystems.getDefault().supportedFileAttributeViews().contains("posix"),
                "POSIX permission checks are not supported on this operating system.");
    }

    private static void setPermissions(Path path, Set<PosixFilePermission> permissions) throws Exception {
        Files.setPosixFilePermissions(path, permissions);
    }
}
