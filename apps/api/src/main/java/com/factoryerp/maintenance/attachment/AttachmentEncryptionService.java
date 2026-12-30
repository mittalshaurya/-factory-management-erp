package com.factoryerp.maintenance.attachment;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.UUID;

/** Authenticated AES-256-GCM encryption for machine attachment payloads. */
@Service
public final class AttachmentEncryptionService {
    private static final String TRANSFORMATION = "AES/GCM/NoPadding";
    private static final int NONCE_BYTES = 12;
    private static final int TAG_BITS = 128;

    private final AttachmentKeyProvider keys;
    private final SecureRandom random;

    @Autowired
    public AttachmentEncryptionService(AttachmentKeyProvider keys) {
        this(keys, new SecureRandom());
    }

    AttachmentEncryptionService(AttachmentKeyProvider keys, SecureRandom random) {
        this.keys = keys;
        this.random = random;
    }

    public EncryptedAttachment encrypt(UUID machineId, String storageObjectKey,
                                       String keyVersion, byte[] plaintext) {
        requireContext(machineId, storageObjectKey, keyVersion);
        if (plaintext == null || plaintext.length == 0) {
            throw new IllegalArgumentException("Attachment content must not be empty.");
        }
        byte[] nonce = new byte[NONCE_BYTES];
        byte[] ciphertext = null;
        byte[] payload = null;
        random.nextBytes(nonce);
        try {
            Cipher cipher = Cipher.getInstance(TRANSFORMATION);
            cipher.init(Cipher.ENCRYPT_MODE, requireKey(keyVersion), new GCMParameterSpec(TAG_BITS, nonce));
            cipher.updateAAD(additionalAuthenticatedData(machineId, storageObjectKey, keyVersion));
            ciphertext = cipher.doFinal(plaintext);
            payload = ByteBuffer.allocate(nonce.length + ciphertext.length)
                    .put(nonce).put(ciphertext).array();
            return new EncryptedAttachment(keyVersion, payload);
        } catch (GeneralSecurityException exception) {
            throw new IllegalStateException("Attachment encryption failed.", exception);
        } finally {
            Arrays.fill(nonce, (byte) 0);
            if (ciphertext != null) Arrays.fill(ciphertext, (byte) 0);
            if (payload != null) Arrays.fill(payload, (byte) 0);
        }
    }

    public byte[] decrypt(UUID machineId, String storageObjectKey, EncryptedAttachment encrypted) {
        if (encrypted == null) throw new IllegalArgumentException("Encrypted attachment is required.");
        String keyVersion = encrypted.keyVersion();
        requireContext(machineId, storageObjectKey, keyVersion);
        byte[] payload = encrypted.payload();
        if (payload == null || payload.length <= NONCE_BYTES + 16) {
            throw new IllegalArgumentException("Encrypted attachment payload is invalid.");
        }
        byte[] nonce = Arrays.copyOfRange(payload, 0, NONCE_BYTES);
        byte[] ciphertext = Arrays.copyOfRange(payload, NONCE_BYTES, payload.length);
        try {
            Cipher cipher = Cipher.getInstance(TRANSFORMATION);
            cipher.init(Cipher.DECRYPT_MODE, requireKey(keyVersion), new GCMParameterSpec(TAG_BITS, nonce));
            cipher.updateAAD(additionalAuthenticatedData(machineId, storageObjectKey, keyVersion));
            return cipher.doFinal(ciphertext);
        } catch (GeneralSecurityException exception) {
            throw new IllegalArgumentException("Attachment authentication failed.", exception);
        } finally {
            Arrays.fill(nonce, (byte) 0);
            Arrays.fill(ciphertext, (byte) 0);
            Arrays.fill(payload, (byte) 0);
        }
    }

    private SecretKey requireKey(String version) {
        SecretKey key = keys.keyForVersion(version);
        if (key == null || !"AES".equalsIgnoreCase(key.getAlgorithm())) {
            throw new IllegalStateException("Attachment key provider did not return a valid AES-256 key.");
        }
        byte[] encoded = key.getEncoded();
        try {
            if (encoded == null || encoded.length != 32) {
                throw new IllegalStateException("Attachment key provider did not return a valid AES-256 key.");
            }
        } finally {
            if (encoded != null) Arrays.fill(encoded, (byte) 0);
        }
        return key;
    }

    private static byte[] additionalAuthenticatedData(UUID machineId, String objectKey, String version) {
        return (machineId + "\n" + objectKey + "\n" + version).getBytes(StandardCharsets.UTF_8);
    }

    private static void requireContext(UUID machineId, String objectKey, String version) {
        if (machineId == null || objectKey == null || objectKey.isBlank()
                || version == null || version.isBlank()) {
            throw new IllegalArgumentException("Machine, storage object key, and key version are required.");
        }
    }

    public record EncryptedAttachment(String keyVersion, byte[] payload) {
        public EncryptedAttachment {
            payload = payload == null ? null : payload.clone();
        }
        @Override public byte[] payload() {
            return payload == null ? null : payload.clone();
        }
        public void destroy() {
            if (payload != null) Arrays.fill(payload, (byte) 0);
        }
    }
}
