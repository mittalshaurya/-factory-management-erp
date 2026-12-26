package com.factoryerp.sync;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/internal/sync/v1")
@ConditionalOnProperty(prefix = "erp.sync.inbound", name = "enabled", havingValue = "true")
public class SyncInboundController {
    private final SyncBearerTokenVerifier tokenVerifier;
    private final SyncInboundService service;

    public SyncInboundController(SyncBearerTokenVerifier tokenVerifier, SyncInboundService service) {
        this.tokenVerifier = tokenVerifier;
        this.service = service;
        if (!tokenVerifier.isConfigured()) {
            throw new IllegalStateException("ERP inbound sync requires ERP_SYNC_SHARED_TOKEN.");
        }
    }

    @PostMapping(value = "/events", consumes = MediaType.APPLICATION_JSON_VALUE)
    public SyncBatchAck receive(@RequestHeader(value = "Authorization", required = false) String authorization,
                                @RequestBody SyncBatchRequest batch) {
        requireToken(authorization);
        return service.apply(batch);
    }

    private void requireToken(String authorization) {
        if (!tokenVerifier.matches(authorization)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid replication credentials.");
        }
    }
}
