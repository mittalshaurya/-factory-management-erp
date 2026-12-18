package com.factoryerp.audit;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/audit")
public class AuditController {
 private final AuditEventRepository events;
 public AuditController(AuditEventRepository events){this.events=events;}
 @GetMapping("/{entityType}/{entityId}") @PreAuthorize("hasAuthority('audit:read')") @Transactional(readOnly=true)
 public List<AuditView> history(@PathVariable String entityType,@PathVariable UUID entityId){
  return events.findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc(entityType,entityId).stream()
   .map(e->new AuditView(e.getId(),e.getAction(),e.getEntityType(),e.getEntityId(),
    e.getActor()==null?null:e.getActor().getUsername(),e.getReason(),e.getBeforeData(),e.getAfterData(),e.getOccurredAt())).toList();
 }
 public record AuditView(UUID id,String action,String entityType,UUID entityId,String actor,String reason,
                         java.util.Map<String,Object> beforeData,java.util.Map<String,Object> afterData,java.time.Instant occurredAt){}
}
