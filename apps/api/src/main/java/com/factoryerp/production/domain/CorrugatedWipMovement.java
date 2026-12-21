package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="production_corrugated_wip_movements")
public class CorrugatedWipMovement {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="job_card_id",nullable=false) private UUID jobCardId;
 @Column(name="movement_type",nullable=false,length=24) private String movementType;
 @Column(nullable=false,precision=14,scale=3) private BigDecimal quantity;
 @Column(nullable=false,length=20) private String unit;
 @Column(name="operation_reference",length=80) private String operationReference;
 @Column(name="reversal_of_movement_id",unique=true) private UUID reversalOfMovementId;
 @Column(nullable=false,length=500) private String reason;
 @Column(name="actor_account_id",nullable=false) private UUID actorAccountId;
 @Column(name="occurred_at",nullable=false,updatable=false) private Instant occurredAt=Instant.now();
 protected CorrugatedWipMovement(){}
 public CorrugatedWipMovement(UUID job,String type,BigDecimal quantity,String unit,String operation,String reason,UUID actor){
  this(job,type,quantity,unit,operation,null,reason,actor);
 }
 public CorrugatedWipMovement(UUID job,String type,BigDecimal quantity,String unit,String operation,UUID reversalOf,String reason,UUID actor){
  this.jobCardId=job;this.movementType=type;this.quantity=quantity;this.unit=unit;this.operationReference=operation;this.reversalOfMovementId=reversalOf;this.reason=reason;this.actorAccountId=actor;
 }
 public UUID getId(){return id;} public UUID getJobCardId(){return jobCardId;} public String getMovementType(){return movementType;} public BigDecimal getQuantity(){return quantity;} public String getUnit(){return unit;} public String getOperationReference(){return operationReference;} public UUID getReversalOfMovementId(){return reversalOfMovementId;} public String getReason(){return reason;} public UUID getActorAccountId(){return actorAccountId;} public Instant getOccurredAt(){return occurredAt;}
}
