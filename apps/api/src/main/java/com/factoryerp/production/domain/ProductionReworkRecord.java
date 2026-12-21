package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="production_rework_records")
public class ProductionReworkRecord {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="job_card_id",nullable=false) private UUID jobCardId;
 @Column(name="defect_reference",nullable=false,length=80) private String defectReference;
 @Column(name="quality_hold_reference",length=80) private String qualityHoldReference;
 @Column(name="affected_quantity",nullable=false,precision=14,scale=3) private BigDecimal affectedQuantity;
 @Column(nullable=false,length=20) private String unit;
 @Column(name="pass_number",nullable=false) private int passNumber;
 @Column(name="quality_disposition_reference",length=80) private String qualityDispositionReference;
 @Column(name="recorded_by",nullable=false) private UUID recordedBy;
 @Column(name="recorded_at",nullable=false,updatable=false) private Instant recordedAt=Instant.now();
 protected ProductionReworkRecord(){}
 public ProductionReworkRecord(UUID job,String defect,String hold,BigDecimal quantity,String unit,int pass,String disposition,UUID actor){
  if(job==null||defect==null||defect.isBlank()||quantity==null||quantity.signum()<=0||unit==null||unit.isBlank()||pass<=0||actor==null)throw new IllegalArgumentException("Rework must retain original Job Card, defect, positive quantity, unit, pass and actor");
  jobCardId=job;defectReference=defect;qualityHoldReference=hold;affectedQuantity=quantity;this.unit=unit;passNumber=pass;qualityDispositionReference=disposition;recordedBy=actor;
 }
 public UUID getId(){return id;} public UUID getJobCardId(){return jobCardId;} public String getDefectReference(){return defectReference;} public BigDecimal getAffectedQuantity(){return affectedQuantity;} public String getUnit(){return unit;} public int getPassNumber(){return passNumber;} public String getQualityDispositionReference(){return qualityDispositionReference;}
}
