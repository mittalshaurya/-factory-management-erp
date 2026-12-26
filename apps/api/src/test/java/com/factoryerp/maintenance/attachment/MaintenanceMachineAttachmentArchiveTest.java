package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class MaintenanceMachineAttachmentArchiveTest {
    @Test
    void archivesWithoutChangingOrDeletingTheStoredObjectReference() {
        UUID machine = UUID.randomUUID();
        UUID actor = UUID.randomUUID();
        String objectKey = UUID.randomUUID().toString();
        var attachment = new MaintenanceMachineAttachment(machine, null, objectKey, "photo.jpg",
                "image/jpeg", 100, "a".repeat(64), actor, "v1");

        attachment.archive(actor, java.time.Instant.parse("2026-12-26T10:00:00Z"));

        assertNotNull(attachment.getArchivedAt());
        assertEquals(actor, attachment.getArchivedByAccountId());
        assertEquals(objectKey, attachment.getStorageObjectKey());
        assertThrows(IllegalStateException.class,
                () -> attachment.archive(actor, java.time.Instant.parse("2026-12-26T10:01:00Z")));
    }

    @Test
    void requiresAnArchiveActorAndTimestamp() {
        var attachment = new MaintenanceMachineAttachment(UUID.randomUUID(), null,
                UUID.randomUUID().toString(), "photo.jpg", "image/jpeg", 100,
                "b".repeat(64), UUID.randomUUID(), "v1");

        assertThrows(IllegalArgumentException.class,
                () -> attachment.archive(null, java.time.Instant.now()));
    }
}
