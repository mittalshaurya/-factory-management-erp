package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.util.Arrays;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class AttachmentEncryptionServiceTest {
    private static final byte[] KEY_BYTES = new byte[32];
    private static final UUID MACHINE_ID = UUID.fromString("c9a12e70-2d18-4d8f-a1a3-8e8d7bfa6b10");
    private static final String OBJECT_KEY = "d3d7f2c4-49a1-4d84-b6e8-31c0a0f9c6e2";
    private static final String KEY_VERSION = "v1";

    @Test
    void encryptsAndDecryptsWithAuthenticatedMachineObjectAndVersionContext() {
        AttachmentEncryptionService service = service(KEY_VERSION);
        byte[] original = "maintenance photograph bytes".getBytes(java.nio.charset.StandardCharsets.UTF_8);

        var encrypted = service.encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, original);
        byte[] decrypted = service.decrypt(MACHINE_ID, OBJECT_KEY, encrypted);

        assertArrayEquals(original, decrypted);
        assertEquals(KEY_VERSION, encrypted.keyVersion());
        assertFalse(Arrays.equals(original, encrypted.payload()));
    }

    @Test
    void usesDifferentNonceForEachEncryption() {
        AttachmentEncryptionService service = service(KEY_VERSION);
        byte[] original = "same content".getBytes(java.nio.charset.StandardCharsets.UTF_8);

        var first = service.encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, original);
        var second = service.encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, original);

        assertFalse(Arrays.equals(first.payload(), second.payload()));
    }

    @Test
    void rejectsCiphertextTampering() {
        AttachmentEncryptionService service = service(KEY_VERSION);
        var encrypted = service.encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, new byte[]{1, 2, 3, 4});
        byte[] altered = encrypted.payload();
        altered[altered.length - 1] ^= 1;

        assertThrows(IllegalArgumentException.class, () -> service.decrypt(MACHINE_ID, OBJECT_KEY,
                new AttachmentEncryptionService.EncryptedAttachment(KEY_VERSION, altered)));
    }

    @Test
    void rejectsDifferentMachineOrObjectContext() {
        AttachmentEncryptionService service = service(KEY_VERSION);
        var encrypted = service.encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, new byte[]{1, 2, 3});

        assertThrows(IllegalArgumentException.class, () -> service.decrypt(UUID.randomUUID(), OBJECT_KEY, encrypted));
        assertThrows(IllegalArgumentException.class, () -> service.decrypt(MACHINE_ID, "another-object", encrypted));
    }

    @Test
    void rejectsEmptyPlaintext() {
        assertThrows(IllegalArgumentException.class,
                () -> service(KEY_VERSION).encrypt(MACHINE_ID, OBJECT_KEY, KEY_VERSION, new byte[0]));
    }

    private static AttachmentEncryptionService service(String version) {
        SecretKey key = new SecretKeySpec(KEY_BYTES.clone(), "AES");
        return new AttachmentEncryptionService(requestedVersion -> {
            assertEquals(version, requestedVersion);
            return key;
        });
    }
}
