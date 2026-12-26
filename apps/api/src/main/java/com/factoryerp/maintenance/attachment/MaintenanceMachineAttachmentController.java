package com.factoryerp.maintenance.attachment;

import com.factoryerp.security.ErpPrincipal;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.UUID;

@RestController
@ConditionalOnProperty(prefix = "erp.attachments", name = "enabled", havingValue = "true")
@RequestMapping("/api/maintenance/machines/{machineId}/attachments")
public class MaintenanceMachineAttachmentController {
    private final MaintenanceMachineAttachmentService service;

    public MaintenanceMachineAttachmentController(MaintenanceMachineAttachmentService service) {
        this.service = service;
    }

    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAuthority('maintenance:work')")
    public ResponseEntity<MaintenanceMachineAttachmentService.AttachmentView> upload(
            @PathVariable UUID machineId,
            @RequestParam(required = false) UUID breakdownId,
            @RequestPart("file") MultipartFile file,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return ResponseEntity.status(201).body(service.upload(machineId, breakdownId, file, actor.getAccountId()));
    }

    @PostMapping("/{attachmentId}/archive")
    @PreAuthorize("hasAuthority('maintenance:work')")
    public MaintenanceMachineAttachmentService.AttachmentView archive(
            @PathVariable UUID machineId, @PathVariable UUID attachmentId,
            @AuthenticationPrincipal ErpPrincipal actor) {
        return service.archive(machineId, attachmentId, actor.getAccountId());
    }

    @GetMapping
    @PreAuthorize("hasAuthority('maintenance:read')")
    public List<MaintenanceMachineAttachmentService.AttachmentView> list(@PathVariable UUID machineId) {
        return service.list(machineId);
    }

    @GetMapping("/{attachmentId}/content")
    @PreAuthorize("hasAuthority('maintenance:read')")
    public ResponseEntity<byte[]> download(@PathVariable UUID machineId, @PathVariable UUID attachmentId) {
        var downloaded = service.download(machineId, attachmentId);
        var metadata = downloaded.metadata();
        byte[] body = downloaded.content();
        downloaded.destroy();
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(metadata.detectedMediaType()))
                .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.attachment()
                        .filename(metadata.originalFilename(), StandardCharsets.UTF_8).build().toString())
                .header("X-Content-Type-Options", "nosniff")
                .header(HttpHeaders.CACHE_CONTROL, "no-store, max-age=0")
                .header(HttpHeaders.PRAGMA, "no-cache")
                .body(body);
    }
}
