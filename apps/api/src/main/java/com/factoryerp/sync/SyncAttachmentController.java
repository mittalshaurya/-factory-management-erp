package com.factoryerp.sync;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.io.InputStream;

@RestController
@RequestMapping("/internal/sync/v1/attachments")
@ConditionalOnProperty(prefix = "erp.sync.inbound", name = "enabled", havingValue = "true")
public class SyncAttachmentController {
    private final SyncBearerTokenVerifier tokenVerifier;
    private final SyncAttachmentReceiverService receiver;
    private final SyncInboundService inboundService;

    public SyncAttachmentController(SyncBearerTokenVerifier tokenVerifier, SyncAttachmentReceiverService receiver,
                                    SyncInboundService inboundService) {
        this.tokenVerifier = tokenVerifier;
        this.receiver = receiver;
        this.inboundService = inboundService;
    }

    @PutMapping(value = "/{objectKey}", consumes = MediaType.APPLICATION_OCTET_STREAM_VALUE)
    public SyncAttachmentReceiverService.StoreResult receive(
            @PathVariable String objectKey,
            @RequestHeader(value = "Authorization", required = false) String authorization,
            @RequestHeader(value = "X-Content-SHA256", required = false) String sha256,
            @RequestHeader(value = "X-Source-Node-ID", required = false) String sourceNodeId,
            HttpServletRequest request) {
        if (!tokenVerifier.matches(authorization)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid replication credentials.");
        }
        inboundService.requireAllowedSourceNode(sourceNodeId);
        try (InputStream content = request.getInputStream()) {
            return receiver.store(objectKey, content, sha256);
        } catch (IllegalArgumentException exception) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, exception.getMessage());
        } catch (IllegalStateException exception) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, exception.getMessage());
        } catch (IOException exception) {
            throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR,
                    "Encrypted attachment could not be stored.");
        }
    }
}
