package com.factoryerp.maintenance.attachment;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.attribute.FileAttribute;
import java.nio.file.attribute.PosixFilePermission;
import java.nio.file.attribute.PosixFilePermissions;
import java.security.SecureRandom;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * One-time provisioning utility. Run explicitly by a server administrator:
 * java ...AttachmentKeyProvisioner <existing-owner-only-directory> <key-version>
 * It never prints or exports key bytes and refuses to overwrite an existing version.
 */
public final class AttachmentKeyProvisioner {
    private static final Pattern VERSION = Pattern.compile("[A-Za-z0-9_-]{1,80}");
    private static final Set<PosixFilePermission> DIRECTORY_PERMISSIONS = Set.of(
            PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE,
            PosixFilePermission.OWNER_EXECUTE);
    private static final Set<PosixFilePermission> FILE_PERMISSIONS = Set.of(
            PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE);

    private AttachmentKeyProvisioner() {}

    public static void main(String[] args) throws IOException {
        if (args.length != 2 || !VERSION.matcher(args[1]).matches()) {
            throw new IllegalArgumentException("Usage: AttachmentKeyProvisioner <existing-key-directory> <key-version>");
        }
        Path directory = Path.of(args[0]).toAbsolutePath().normalize();
        if (Files.isSymbolicLink(directory)
                || !Files.isDirectory(directory, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalArgumentException("Key directory must already exist and must not be a symbolic link.");
        }
        verifyDirectoryPermissions(directory);
        Path keyFile = directory.resolve(args[1] + ".key");
        byte[] key = new byte[32];
        boolean created = false;
        new SecureRandom().nextBytes(key);
        try {
            createOwnerOnlyKeyFile(keyFile);
            created = true;
            Files.write(keyFile, key, java.nio.file.StandardOpenOption.WRITE);
            System.out.println("Created 256-bit attachment key version " + args[1]
                    + ". Securely escrow and back up this key before production use.");
        } catch (IOException | RuntimeException exception) {
            if (created) Files.deleteIfExists(keyFile);
            throw exception;
        } finally {
            java.util.Arrays.fill(key, (byte) 0);
        }
    }

    private static void verifyDirectoryPermissions(Path directory) throws IOException {
        try {
            Set<PosixFilePermission> permissions = Files.getPosixFilePermissions(directory, LinkOption.NOFOLLOW_LINKS);
            if (!permissions.containsAll(DIRECTORY_PERMISSIONS)
                    || permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalArgumentException("Key directory must be owner-only with owner read/write/execute access.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must apply and verify equivalent OS ACLs before running this utility.
        }
    }

    private static void createOwnerOnlyKeyFile(Path keyFile) throws IOException {
        try {
            FileAttribute<Set<PosixFilePermission>> attribute =
                    PosixFilePermissions.asFileAttribute(FILE_PERMISSIONS);
            Files.createFile(keyFile, attribute);
        } catch (UnsupportedOperationException exception) {
            Files.createFile(keyFile);
        }
    }
}
