package com.factoryerp.sync;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class SyncBearerTokenVerifierTest {
    @Test
    void acceptsOnlyExactBearerToken() {
        SyncBearerTokenVerifier verifier = new SyncBearerTokenVerifier("long-random-test-token");

        assertTrue(verifier.matches("Bearer long-random-test-token"));
        assertFalse(verifier.matches("long-random-test-token"));
        assertFalse(verifier.matches("Bearer wrong-token"));
        assertFalse(verifier.matches(null));
    }

    @Test
    void rejectsRequestsWhenNoTokenIsConfigured() {
        SyncBearerTokenVerifier verifier = new SyncBearerTokenVerifier("");

        assertFalse(verifier.isConfigured());
        assertFalse(verifier.matches("Bearer anything"));
    }
}
