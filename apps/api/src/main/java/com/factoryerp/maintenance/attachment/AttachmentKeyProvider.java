package com.factoryerp.maintenance.attachment;

import javax.crypto.SecretKey;

/** Resolves an attachment-encryption key by its persisted version identifier. */
@FunctionalInterface
public interface AttachmentKeyProvider {
    SecretKey keyForVersion(String version);
}
