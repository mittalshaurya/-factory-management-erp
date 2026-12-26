package com.factoryerp.maintenance.attachment;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Reads pre-provisioned 256-bit keys from the factory server's protected key directory.
 * This class never creates, rotates, copies, or logs key material.
 */
@Component
public final class LocalFileAttachmentKeyProvider implements AttachmentKeyProvider {
    private static final Pattern VERSION = Pattern.compile("[A-Za-z0-9_-]{1,80}");

    private final String configuredDirectory;

    public LocalFileAttachmentKeyProvider(
            @Value("${erp.attachments.key-directory:}") String configuredDirectory) {
        this.configuredDirectory = configuredDirectory == null ? "" : configuredDirectory.strip();
    }

    @Override
    public SecretKey keyForVersion(String version) {
        if (version == null || !VERSION.matcher(version).matches()) {
            throw new IllegalStateException("Attachment encryption key version is invalid.");
        }
        if (configuredDirectory.isBlank()) {
            throw new IllegalStateException("Attachment encryption key directory is not configured.");
        }

        Path directory = Path.of(configuredDirectory).toAbsolutePath().normalize();
        Path keyFile = directory.resolve(version + ".key").normalize();
        if (!keyFile.startsWith(directory) || Files.isSymbolicLink(directory)
                || Files.isSymbolicLink(keyFile)
                || !Files.isDirectory(directory, LinkOption.NOFOLLOW_LINKS)
                || !Files.isRegularFile(keyFile, LinkOption.NOFOLLOW_LINKS)) {
            throw new IllegalStateException("Attachment encryption key file is unavailable or unsafe.");
        }

        verifyOwnerOnlyPermissions(directory, true);
        verifyOwnerOnlyPermissions(keyFile, false);

        try {
            byte[] material = Files.readAllBytes(keyFile);
            if (material.length != 32) {
                java.util.Arrays.fill(material, (byte) 0);
                throw new IllegalStateException("Attachment encryption key must contain exactly 32 bytes.");
            }
            try {
                return new SecretKeySpec(material, "AES");
            } finally {
                java.util.Arrays.fill(material, (byte) 0);
            }
        } catch (IOException exception) {
            throw new IllegalStateException("Attachment encryption key could not be read.", exception);
        }
    }

    private void verifyOwnerOnlyPermissions(Path path, boolean directory) {
        try {
            Set<PosixFilePermission> permissions = Files.getPosixFilePermissions(path, LinkOption.NOFOLLOW_LINKS);
            if (permissions.stream().anyMatch(permission ->
                    permission.name().startsWith("GROUP_") || permission.name().startsWith("OTHERS_"))) {
                throw new IllegalStateException("Attachment key storage permissions must be owner-only.");
            }
            if (!permissions.contains(PosixFilePermission.OWNER_READ)
                    || (directory && !permissions.contains(PosixFilePermission.OWNER_EXECUTE))) {
                throw new IllegalStateException("Attachment key storage must be accessible only by its owner.");
            }
        } catch (UnsupportedOperationException exception) {
            // Non-POSIX deployments must protect this directory with their OS ACL mechanism.
        } catch (IOException exception) {
            throw new IllegalStateException("Attachment key storage permissions could not be verified.", exception);
        }
    }
}
