package com.factoryerp.audit;
import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
@Entity @Table(name="audit_events")
public class AuditEvent {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY) @JoinColumn(name="actor_account_id") private UserAccount actor;
 @Column(nullable=false,length=80) private String action;
 @Column(name="entity_type",nullable=false,length=80) private String entityType;
 @Column(name="entity_id",nullable=false) private UUID entityId;
 @Column(length=500) private String reason;
 @JdbcTypeCode(SqlTypes.JSON) @Column(name="before_data",columnDefinition="jsonb") private Map<String,Object> beforeData;
 @JdbcTypeCode(SqlTypes.JSON) @Column(name="after_data",columnDefinition="jsonb") private Map<String,Object> afterData;
 @CreationTimestamp @Column(name="occurred_at",nullable=false,updatable=false) private Instant occurredAt;
 protected AuditEvent(){}
 public AuditEvent(UserAccount actor,String action,String entityType,UUID entityId,String reason,Map<String,Object> beforeData,Map<String,Object> afterData){
  this.actor=actor;this.action=action;this.entityType=entityType;this.entityId=entityId;this.reason=reason;this.beforeData=beforeData;this.afterData=afterData;
 }
 public UUID getId(){return id;} public UserAccount getActor(){return actor;} public String getAction(){return action;}
 public String getEntityType(){return entityType;} public UUID getEntityId(){return entityId;} public String getReason(){return reason;}
 public Map<String,Object> getBeforeData(){return beforeData;} public Map<String,Object> getAfterData(){return afterData;} public Instant getOccurredAt(){return occurredAt;}
}
