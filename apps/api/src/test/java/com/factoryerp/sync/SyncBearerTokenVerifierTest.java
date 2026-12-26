package com.factoryerp.sync;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class SyncBearerTokenVerifierTest {
    @Test
    void acceptsOnlyExactBearerToken() {
        SyncBearerTokenVerifier verifier = new SyncBearerTokenVerifier("long-random-test-token-which-is-at-least-32-chars");

        assertTrue(verifier.matches("Bearer long-random-test-token-which-is-at-least-32-chars"));
        assertFalse(verifier.matches("long-random-test-token"));
        assertFalse(verifier.matches("Bearer wrong-token"));
        assertFalse(verifier.matches(null));
    }

    @Test
    void rejectsWeakConfiguredTokens() {
        SyncBearerTokenVerifier verifier = new SyncBearerTokenVerifier("too-short");
        assertFalse(verifier.isConfigured());
        assertFalse(verifier.matches("Bearer too-short"));
    }

    @Test
    void rejectsRequestsWhenNoTokenIsConfigured() {
        SyncBearerTokenVerifier verifier = new SyncBearerTokenVerifier("");

        assertFalse(verifier.isConfigured());
        assertFalse(verifier.matches("Bearer anything"));
    }
}
