package com.factoryerp.attachments;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.constraints.NotBlank;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.*;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.mvc.method.annotation.StreamingResponseBody;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@ConditionalOnProperty(prefix="erp.attachments",name="enabled",havingValue="true")
@RequestMapping("/api/attachments")
public class ErpRecordAttachmentController {
    private static final Map<String,String> READ=Map.of("PURCHASES","purchases:read","QUALITY","quality:read","WAREHOUSE","warehouse:read","MAINTENANCE","maintenance:read","DISPATCH","dispatch:read","SALES","sales:orders:read","PRODUCTION","production:read");
    private static final Map<String,String> WRITE=Map.of("PURCHASES","purchases:write","QUALITY","quality:report","WAREHOUSE","warehouse:write","MAINTENANCE","maintenance:work","DISPATCH","dispatch:write","SALES","sales:orders:write","PRODUCTION","production:job-cards:manage");
    private final ErpRecordAttachmentService service;
    public ErpRecordAttachmentController(ErpRecordAttachmentService service){this.service=service;}

    @PostMapping(value="/{module}/{recordType}/{recordId}",consumes=MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("isAuthenticated()")
    public ResponseEntity<ErpRecordAttachmentService.AttachmentView> upload(@PathVariable String module,@PathVariable String recordType,
            @PathVariable UUID recordId,@RequestPart("file") MultipartFile file,Authentication auth,
            @AuthenticationPrincipal ErpPrincipal actor){
        requireWrite(auth,module,recordType);
        return ResponseEntity.status(HttpStatus.CREATED).body(service.upload(module,recordType,recordId,file,actor.getAccountId()));
    }

    @GetMapping("/{module}/{recordType}/{recordId}") @PreAuthorize("isAuthenticated()")
    public List<ErpRecordAttachmentService.AttachmentView> list(@PathVariable String module,@PathVariable String recordType,
            @PathVariable UUID recordId,Authentication auth){
        requireRead(auth,module);return service.list(module,recordType,recordId);
    }

    @GetMapping("/{attachmentId}/content") @PreAuthorize("isAuthenticated()")
    public ResponseEntity<StreamingResponseBody> download(@PathVariable UUID attachmentId,Authentication auth){
        requireRead(auth,service.moduleForAttachment(attachmentId));
        var downloaded=service.download(attachmentId);
        byte[] plaintext=downloaded.content();
        StreamingResponseBody stream=output->{try{output.write(plaintext);}finally{java.util.Arrays.fill(plaintext,(byte)0);}};
        return ResponseEntity.ok().contentType(MediaType.parseMediaType(downloaded.metadata().detectedMediaType()))
                .header(HttpHeaders.CONTENT_DISPOSITION,ContentDisposition.attachment()
                        .filename(downloaded.metadata().originalFilename(),StandardCharsets.UTF_8).build().toString())
                .header("X-Content-Type-Options","nosniff")
                .header(HttpHeaders.CACHE_CONTROL,"no-store, max-age=0")
                .header(HttpHeaders.PRAGMA,"no-cache").body(stream);
    }

    @PostMapping("/{attachmentId}/archive") @PreAuthorize("isAuthenticated()")
    public ErpRecordAttachmentService.AttachmentView archive(@PathVariable UUID attachmentId,Authentication auth,
            @AuthenticationPrincipal ErpPrincipal actor){
        requireWrite(auth,service.moduleForAttachment(attachmentId),service.recordTypeForAttachment(attachmentId));return service.archive(attachmentId,actor.getAccountId());
    }

    @PostMapping("/{attachmentId}/rotate-key") @PreAuthorize("hasAuthority('attachments:key:rotate')")
    public ErpRecordAttachmentService.AttachmentView rotate(@PathVariable UUID attachmentId,
            @RequestParam @NotBlank String targetVersion,@AuthenticationPrincipal ErpPrincipal actor){
        return service.rotateKey(attachmentId,targetVersion,actor.getAccountId());
    }

    private static void requireRead(Authentication auth,String module){
        Map<String,String> required=READ;
        String permission=required.get(module==null?"":module.toUpperCase(java.util.Locale.ROOT));
        if(permission==null||auth==null||auth.getAuthorities().stream().map(GrantedAuthority::getAuthority).noneMatch(permission::equals))
            throw new AccessDeniedException("The current account does not have permission to access attachments for this module.");
    }
    private static void requireWrite(Authentication auth,String module,String recordType){
        String key=module==null?"":module.toUpperCase(java.util.Locale.ROOT);
        String permission=WRITE.get(key);
        String type=recordType==null?"":recordType.toUpperCase(java.util.Locale.ROOT);
        if("QUALITY".equals(key)&&("SECONDARY_INSPECTION".equals(type)||"ADMIN_REVIEW".equals(type)))
            permission="quality:special-attention:review";
        if("QUALITY".equals(key)&&"INWARD_INSPECTION".equals(type))
            permission="quality:inward:inspect";
        if("QUALITY".equals(key)&&"FINISHED_BOX_INSPECTION".equals(type))
            permission="quality:finished-box:inspect";
        if("PRODUCTION".equals(key)){
            if("STAGE_RECORD".equals(type))permission="production:stage:record";
            else if("REWORK_RECORD".equals(type))permission="production:rework:record";
        }
        if("DISPATCH".equals(key)&&("TRANSPORTER".equals(type)||"VEHICLE".equals(type)))
            permission="dispatch:transport:manage";
        if(permission==null||auth==null||auth.getAuthorities().stream().map(GrantedAuthority::getAuthority).noneMatch(permission::equals))
            throw new AccessDeniedException("The current account does not have permission to modify attachments for this record type.");
    }
}
