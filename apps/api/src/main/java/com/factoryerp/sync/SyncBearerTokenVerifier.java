package com.factoryerp.sync;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@Component
public class SyncBearerTokenVerifier {
    private final String expectedToken;

    public SyncBearerTokenVerifier(@Value("${erp.sync.shared-token:}") String expectedToken) {
        this.expectedToken = expectedToken == null ? "" : expectedToken;
    }

    public boolean isConfigured() {
        return expectedToken.length() >= 32;
    }

    public boolean matches(String authorizationHeader) {
        if (!isConfigured() || authorizationHeader == null
                || !authorizationHeader.startsWith("Bearer ")) {
            return false;
        }
        byte[] expected = expectedToken.getBytes(StandardCharsets.UTF_8);
        byte[] supplied = authorizationHeader.substring(7).getBytes(StandardCharsets.UTF_8);
        return MessageDigest.isEqual(expected, supplied);
    }
}
