package com.factoryerp.maintenance.attachment;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.nio.file.DirectoryStream;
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
import java.util.regex.Pattern;

/**
 * Explicit one-shot copy of already-encrypted attachment objects to an existing
 * mounted replica directory. It does not schedule itself, delete local objects,
 * or claim that PostgreSQL metadata has been replicated.
 */
public final class AttachmentReplicaSync {
    private static final Pattern OBJECT_NAME =
            Pattern.compile("[0-9a-fA-F-]{36}\\.enc");
    private static final Set<PosixFilePermission> OWNER_ONLY = Set.of(
            PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE,
            PosixFilePermission.OWNER_EXECUTE);

    private AttachmentReplicaSync() {}

    public static void main(String[] args) throws IOException {
        if (args.length != 2) {
            throw new IllegalArgumentException(
                    "Usage: AttachmentReplicaSync <local-object-directory> <existing-mounted-replica-directory>");
        }
        Result result = replicate(Path.of(args[0]), Path.of(args[1]));
        System.out.println("Encrypted objects copied: " + result.copied()
                + "; already present and verified: " + result.alreadyPresent()
                + "; local objects retained.");
        System.out.println("This operation copies file objects only; it does not replicate PostgreSQL metadata.");
    }

    public static Result replicate(Path sourceDirectory, Path replicaDirectory) throws IOException {
        Path source = requireDirectory(sourceDirectory, "Local attachment directory");
        Path replica = requireDirectory(replicaDirectory, "Mounted replica directory");
        if (source.startsWith(replica) || replica.startsWith(source)) {
            throw new IllegalArgumentException("Source and replica directories must not overlap.");
        }
        verifyOwnerOnly(source);
        verifyOwnerOnly(replica);

        int copied = 0;
        int alreadyPresent = 0;
        try (DirectoryStream<Path> entries = Files.newDirectoryStream(source)) {
            for (Path object : entries) {
                String filename = object.getFileName().toString();
                if (!OBJECT_NAME.matcher(filename).matches()) continue;
                if (Files.isSymbolicLink(object)
                        || !Files.isRegularFile(object, LinkOption.NOFOLLOW_LINKS)) {
                    throw new IllegalStateException("Attachment source contains an unsafe object.");
                }
                verifyOwnerOnlyFile(object);
                if (Files.size(object) <= 28) {
                    throw new IllegalStateException("Encrypted attachment object is too small to be valid.");
                }
                String objectKey = filename.substring(0, filename.length() - 4);
                try {
                    if (!UUID.fromString(objectKey).toString().equalsIgnoreCase(objectKey)) {
                        throw new IllegalStateException("Attachment source contains an invalid object name.");
                    }
                } catch (IllegalArgumentException exception) {
                    throw new IllegalStateException("Attachment source contains an invalid object name.", exception);
                }

                Path target = replica.resolve(filename);
                if (Files.exists(target, LinkOption.NOFOLLOW_LINKS)) {
                    if (Files.isSymbolicLink(target)
                            || !Files.isRegularFile(target, LinkOption.NOFOLLOW_LINKS)) {
                        throw new IllegalStateException("Replica already contains an unsafe object: " + filename);
                    }
                    verifyOwnerOnlyFile(target);
                    if (!sha256(object).equals(sha256(target))) {
                        throw new IllegalStateException("Replica already contains a conflicting object: " + filename);
                    }
                    alreadyPresent++;
                    continue;
                }
                copyVerifiedWithoutOverwrite(object, target);
                copied++;
            }
        }
        return new Result(copied, alreadyPresent);
    }

    private static Path requireDirectory(Path supplied, String label) throws IOException {
        Path path = supplied.toAbsolutePath().normalize();
        if (Files.isSymbolicLink(path) || !Files.isDirectory(path, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalArgumentException(label + " must already exist and must not be a symbolic link.");
        }
        return path;
    }

    private static void verifyOwnerOnly(Path directory) throws IOException {
        try {
            Set<PosixFilePermission> permissions =
                    Files.getPosixFilePermissions(directory, LinkOption.NOFOLLOW_LINKS);
            if (!permissions.containsAll(OWNER_ONLY)
                    || permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalStateException("Attachment replica directories must be owner-only.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must apply equivalent restrictive OS ACLs.
        }
    }

    private static void verifyOwnerOnlyFile(Path file) throws IOException {
        try {
            Set<PosixFilePermission> permissions =
                    Files.getPosixFilePermissions(file, LinkOption.NOFOLLOW_LINKS);
            if (!permissions.contains(PosixFilePermission.OWNER_READ)
                    || permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalStateException("Attachment replica files must be owner-only.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must apply equivalent restrictive OS ACLs.
        }
    }

    private static void copyVerifiedWithoutOverwrite(Path source, Path target) throws IOException {
        Path temporary = createOwnerOnlyTemp(target.getParent());
        try {
            try (FileChannel input = FileChannel.open(source, StandardOpenOption.READ);
                 FileChannel output = FileChannel.open(temporary, StandardOpenOption.WRITE)) {
                long position = 0;
                long size = input.size();
                while (position < size) {
                    long moved = input.transferTo(position, Math.min(1024 * 1024, size - position), output);
                    if (moved <= 0) throw new IOException("Could not complete attachment replica copy.");
                    position += moved;
                }
                output.force(true);
            }
            if (!sha256(source).equals(sha256(temporary))) {
                throw new IOException("Attachment replica checksum verification failed.");
            }
            try {
                Files.move(temporary, target);
            } catch (java.nio.file.FileAlreadyExistsException exception) {
                if (Files.isSymbolicLink(target)
                        || !Files.isRegularFile(target, LinkOption.NOFOLLOW_LINKS)) {
                    throw new IllegalStateException("Replica target was concurrently created unsafely.", exception);
                }
                verifyOwnerOnlyFile(target);
                if (!sha256(source).equals(sha256(target))) {
                    throw new IllegalStateException("Replica target was concurrently created with different content.", exception);
                }
            }
        } finally {
            Files.deleteIfExists(temporary);
        }
    }

    private static Path createOwnerOnlyTemp(Path directory) throws IOException {
        try {
            FileAttribute<Set<PosixFilePermission>> attribute =
                    PosixFilePermissions.asFileAttribute(Set.of(
                            PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE));
            return Files.createTempFile(directory, ".attachment-replica-", ".tmp", attribute);
        } catch (UnsupportedOperationException exception) {
            return Files.createTempFile(directory, ".attachment-replica-", ".tmp");
        }
    }

    private static String sha256(Path path) throws IOException {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            try (var input = Files.newInputStream(path)) {
                byte[] buffer = new byte[64 * 1024];
                int read;
                while ((read = input.read(buffer)) != -1) digest.update(buffer, 0, read);
                java.util.Arrays.fill(buffer, (byte) 0);
            }
            return HexFormat.of().formatHex(digest.digest());
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable.", exception);
        }
    }

    public record Result(int copied, int alreadyPresent) {}
}
