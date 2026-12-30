package com.factoryerp.maintenance.attachment;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRecord;
import com.factoryerp.maintenance.persistence.MaintenanceBreakdownRepository;
import com.factoryerp.security.UserAccount;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.time.Instant;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class MaintenanceMachineAttachmentServiceTest {
    @TempDir Path storage;
    private static final byte[] KEY_BYTES = new byte[32];

    @AfterEach
    void clearTransactionSynchronization() {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.clearSynchronization();
        }
    }

    @Test
    void uploadsEncryptsDownloadsVerifiesAndArchivesWithoutDeletingObject() throws Exception {
        setPrivateDirectory(storage);
        UUID machineId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId)));
        MaintenanceMachineAttachmentRepository repository = mock(MaintenanceMachineAttachmentRepository.class);
        AtomicReference<MaintenanceMachineAttachment> persisted = new AtomicReference<>();
        when(repository.saveAndFlush(any(MaintenanceMachineAttachment.class))).thenAnswer(invocation -> {
            MaintenanceMachineAttachment attachment = invocation.getArgument(0);
            persisted.set(attachment);
            return attachment;
        });
        AttachmentKeyProvider keys = version -> {
            assertEquals("v1", version);
            SecretKey key = new SecretKeySpec(KEY_BYTES.clone(), "AES");
            return key;
        };
        AttachmentEncryptionService encryption = new AttachmentEncryptionService(keys);
        MaintenanceMachineAttachmentService service = new MaintenanceMachineAttachmentService(
                machines, mock(MaintenanceBreakdownRepository.class), repository,
                new AttachmentContentTypeDetector(), encryption, mock(AuditService.class),
                storage.toString(), "v1", 1024);
        byte[] jpeg = new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 1, 2, 3, 4, 5};
        MockMultipartFile file = new MockMultipartFile("file", "machine.jpg", "image/jpeg", jpeg);

        TransactionSynchronizationManager.initSynchronization();
        var uploaded = service.upload(machineId, null, file, actorId);
        MaintenanceMachineAttachment saved = persisted.get();
        assertNotNull(saved);
        Path encryptedObject = storage.resolve(saved.getStorageObjectKey() + ".enc");
        assertTrue(Files.isRegularFile(encryptedObject));
        assertFalse(java.util.Arrays.equals(jpeg, Files.readAllBytes(encryptedObject)));
        try {
            assertEquals(Set.of(PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE),
                    Files.getPosixFilePermissions(encryptedObject));
        } catch (UnsupportedOperationException ignored) {
            // Non-POSIX deployments must apply equivalent native ACLs.
        }

        when(repository.findByIdAndMachineIdAndArchivedAtIsNull(uploaded.id(), machineId))
                .thenReturn(Optional.of(saved));
        var downloaded = service.download(machineId, uploaded.id());
        assertArrayEquals(jpeg, downloaded.content());
        downloaded.destroy();

        when(repository.findActiveByIdAndMachineIdForUpdate(uploaded.id(), machineId))
                .thenReturn(Optional.of(saved));
        var archived = service.archive(machineId, uploaded.id(), actorId);
        assertNotNull(archived.archivedAt());
        assertEquals(actorId, archived.archivedByAccountId());
        assertTrue(Files.exists(encryptedObject), "Archive must retain encrypted bytes.");
        verify(repository).saveAndFlush(any(MaintenanceMachineAttachment.class));
    }

    @Test
    void rejectsBreakdownFromAnotherMachineBeforeWritingAnyFile() throws Exception {
        setPrivateDirectory(storage);
        UUID machineId = UUID.randomUUID();
        UUID otherMachineId = UUID.randomUUID();
        UUID breakdownId = UUID.randomUUID();
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId)));
        MaintenanceBreakdownRepository breakdowns = mock(MaintenanceBreakdownRepository.class);
        when(breakdowns.findById(breakdownId)).thenReturn(Optional.of(new MaintenanceBreakdownRecord(
                "OTHER-MACHINE", otherMachineId, "Hydraulic leak", mock(UserAccount.class), Instant.now())));
        MaintenanceMachineAttachmentService service = new MaintenanceMachineAttachmentService(
                machines, breakdowns, mock(MaintenanceMachineAttachmentRepository.class),
                new AttachmentContentTypeDetector(),
                new AttachmentEncryptionService(version -> new SecretKeySpec(KEY_BYTES.clone(), "AES")),
                mock(AuditService.class), storage.toString(), "v1", 1024);
        MockMultipartFile file = new MockMultipartFile("file", "machine.jpg", "image/jpeg",
                new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 1});

        assertThrows(ConflictException.class,
                () -> service.upload(machineId, breakdownId, file, UUID.randomUUID()));
        try (var entries = Files.list(storage)) {
            assertEquals(0, entries.count());
        }
    }

    @Test
    void rejectsUploadsAboveConfiguredPlaintextLimit() throws Exception {
        setPrivateDirectory(storage);
        UUID machineId = UUID.randomUUID();
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId)));
        MaintenanceMachineAttachmentService service = new MaintenanceMachineAttachmentService(
                machines, mock(MaintenanceBreakdownRepository.class),
                mock(MaintenanceMachineAttachmentRepository.class), new AttachmentContentTypeDetector(),
                new AttachmentEncryptionService(version -> new SecretKeySpec(KEY_BYTES.clone(), "AES")),
                mock(AuditService.class), storage.toString(), "v1", 4);
        MockMultipartFile file = new MockMultipartFile("file", "machine.jpg", "image/jpeg",
                new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 1, 2});

        assertThrows(IllegalArgumentException.class,
                () -> service.upload(machineId, null, file, UUID.randomUUID()));
        try (var entries = Files.list(storage)) {
            assertEquals(0, entries.count());
        }
    }


    @Test
    void removesNewEncryptedObjectWhenDatabaseTransactionRollsBack() throws Exception {
        setPrivateDirectory(storage);
        UUID machineId = UUID.randomUUID();
        MachineRegistryLookup machines = mock(MachineRegistryLookup.class);
        when(machines.findById(machineId)).thenReturn(Optional.of(machine(machineId)));
        AtomicReference<MaintenanceMachineAttachment> persisted = new AtomicReference<>();
        MaintenanceMachineAttachmentRepository repository = mock(MaintenanceMachineAttachmentRepository.class);
        when(repository.saveAndFlush(any(MaintenanceMachineAttachment.class))).thenAnswer(invocation -> {
            MaintenanceMachineAttachment attachment = invocation.getArgument(0);
            persisted.set(attachment);
            return attachment;
        });
        MaintenanceMachineAttachmentService service = new MaintenanceMachineAttachmentService(
                machines, mock(MaintenanceBreakdownRepository.class), repository,
                new AttachmentContentTypeDetector(),
                new AttachmentEncryptionService(version -> new SecretKeySpec(KEY_BYTES.clone(), "AES")),
                mock(AuditService.class), storage.toString(), "v1", 1024);
        MockMultipartFile file = new MockMultipartFile("file", "machine.png", "image/png",
                new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1});
        TransactionSynchronizationManager.initSynchronization();

        var uploaded = service.upload(machineId, null, file, UUID.randomUUID());
        Path encryptedObject = storage.resolve(persisted.get().getStorageObjectKey() + ".enc");
        assertTrue(Files.exists(encryptedObject));
        for (var synchronization : TransactionSynchronizationManager.getSynchronizations()) {
            synchronization.afterCompletion(org.springframework.transaction.support.TransactionSynchronization.STATUS_ROLLED_BACK);
        }

        assertFalse(Files.exists(encryptedObject));
    }


    @Test
    void rotatesKeyByCopyOnWriteAndRetainsPreviousEncryptedObject() throws Exception {
        setPrivateDirectory(storage);
        UUID machineId = UUID.randomUUID();
        UUID uploaderId = UUID.randomUUID();
        UUID actorId = UUID.randomUUID();
        String oldObjectKey = UUID.randomUUID().toString();
        byte[] plaintext = new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 7, 6, 5, 4};
        byte[] oldKeyBytes = new byte[32];
        byte[] newKeyBytes = new byte[32];
        java.util.Arrays.fill(newKeyBytes, (byte) 3);
        java.util.Map<String, SecretKey> keyVersions = java.util.Map.of(
                "v1", new SecretKeySpec(oldKeyBytes, "AES"),
                "v2", new SecretKeySpec(newKeyBytes, "AES"));
        AttachmentEncryptionService encryption = new AttachmentEncryptionService(version -> {
            SecretKey key = keyVersions.get(version);
            if (key == null) throw new IllegalStateException("Unknown test key version.");
            return key;
        });
        String checksum = java.util.HexFormat.of().formatHex(
                java.security.MessageDigest.getInstance("SHA-256").digest(plaintext));
        MaintenanceMachineAttachment attachment = new MaintenanceMachineAttachment(machineId, null,
                oldObjectKey, "machine.jpg", "image/jpeg", plaintext.length, checksum, uploaderId, "v1");
        UUID attachmentId = attachment.getId();
        Path oldPath = storage.resolve(oldObjectKey + ".enc");
        var oldEnvelope = encryption.encrypt(machineId, oldObjectKey, "v1", plaintext);
        byte[] oldPayload = oldEnvelope.payload();
        Files.write(oldPath, oldPayload);
        java.util.Arrays.fill(oldPayload, (byte) 0);
        oldEnvelope.destroy();
        try {
            Files.setPosixFilePermissions(oldPath, Set.of(PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE));
        } catch (UnsupportedOperationException ignored) {}

        MaintenanceMachineAttachmentRepository repository = mock(MaintenanceMachineAttachmentRepository.class);
        when(repository.findByIdForUpdate(attachmentId)).thenReturn(Optional.of(attachment));
        when(repository.findByIdAndMachineIdAndArchivedAtIsNull(attachmentId, machineId))
                .thenReturn(Optional.of(attachment));
        MaintenanceMachineAttachmentService service = new MaintenanceMachineAttachmentService(
                mock(MachineRegistryLookup.class), mock(MaintenanceBreakdownRepository.class), repository,
                new AttachmentContentTypeDetector(), encryption, mock(AuditService.class),
                storage.toString(), "v1", 1024);
        TransactionSynchronizationManager.initSynchronization();

        var rotated = service.rotateEncryptionKey(attachmentId, "v2", actorId);

        assertEquals("v2", rotated.encryptionKeyVersion());
        assertNotEquals(oldObjectKey, attachment.getStorageObjectKey());
        Path newPath = storage.resolve(attachment.getStorageObjectKey() + ".enc");
        assertTrue(Files.exists(oldPath), "Old encrypted object remains available for backup-window recovery.");
        assertTrue(Files.exists(newPath));
        var downloaded = service.download(machineId, attachmentId);
        assertArrayEquals(plaintext, downloaded.content());
        downloaded.destroy();
    }

    private static MachineRegistryLookup.MachineSnapshot machine(UUID id) {
        return new MachineRegistryLookup.MachineSnapshot(id, "M-TEST", "Test machine", "PRODUCTION",
                null, null, null, null, null, "Test area", true, UUID.randomUUID().toString(),
                Instant.now(), Instant.now());
    }

    private static void setPrivateDirectory(Path directory) throws Exception {
        try {
            Files.setPosixFilePermissions(directory, Set.of(PosixFilePermission.OWNER_READ,
                    PosixFilePermission.OWNER_WRITE, PosixFilePermission.OWNER_EXECUTE));
        } catch (UnsupportedOperationException ignored) {
            // Non-POSIX systems must use restrictive native ACLs.
        }
    }
}
