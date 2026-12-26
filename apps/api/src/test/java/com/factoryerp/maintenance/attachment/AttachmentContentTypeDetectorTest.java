package com.factoryerp.maintenance.attachment;

import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;

import static org.junit.jupiter.api.Assertions.*;

class AttachmentContentTypeDetectorTest {
    private final AttachmentContentTypeDetector detector = new AttachmentContentTypeDetector();

    @Test
    void detectsSupportedTypesFromFileSignatures() {
        assertEquals("image/jpeg", detector.detect(new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0, 0}));
        assertEquals("image/png", detector.detect(new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A}));
        assertEquals("application/pdf", detector.detect("%PDF-1.7".getBytes(StandardCharsets.US_ASCII)));
    }

    @Test
    void rejectsUnsupportedAndShortContent() {
        assertThrows(IllegalArgumentException.class, () -> detector.detect(new byte[]{1, 2, 3, 4, 5}));
        assertThrows(IllegalArgumentException.class, () -> detector.detect(new byte[0]));
    }
}
