package com.factoryerp.maintenance.attachment;

import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;

/** Conservative signature-based allow-list; never trusts the multipart Content-Type header. */
@Component
public final class AttachmentContentTypeDetector {
    public String detect(byte[] content) {
        if (content == null || content.length < 5) {
            throw new IllegalArgumentException("Attachment file is empty or unsupported.");
        }
        if (startsWith(content, new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF})) return "image/jpeg";
        if (startsWith(content, new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A})) return "image/png";
        if (startsWith(content, "%PDF-".getBytes(StandardCharsets.US_ASCII))) return "application/pdf";
        throw new IllegalArgumentException("Unsupported attachment type. Allowed types are JPEG, PNG and PDF.");
    }

    private static boolean startsWith(byte[] content, byte[] signature) {
        if (content.length < signature.length) return false;
        for (int index = 0; index < signature.length; index++) {
            if (content[index] != signature[index]) return false;
        }
        return true;
    }
}
