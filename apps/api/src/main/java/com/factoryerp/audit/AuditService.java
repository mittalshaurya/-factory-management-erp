package com.factoryerp.audit;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.Map;
import java.util.UUID;
@Service
public class AuditService {
 private final AuditEventRepository events;private final UserAccountRepository accounts;
 public AuditService(AuditEventRepository events,UserAccountRepository accounts){this.events=events;this.accounts=accounts;}
 @Transactional public void record(UUID actorId,String action,String type,UUID entityId,String reason,
                                  Map<String,Object> before,Map<String,Object> after){
  UserAccount actor=actorId==null?null:accounts.getReferenceById(actorId);
  events.save(new AuditEvent(actor,action,type,entityId,reason,before,after));
 }
}
