package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
@Entity @Table(name="production_stage_records")
public class ProductionStageRecord {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="job_card_id",nullable=false) private UUID jobCardId;
 @Enumerated(EnumType.STRING) @Column(nullable=false,length=32) private ProductionStage stage;
 @Column(name="operation_date",nullable=false) private LocalDate operationDate;
 @Column(name="machine_reference",length=80) private String machineReference;
 @Column(name="shift_reference",length=80) private String shiftReference;
 @Column(name="operator_account_id",nullable=false) private UUID operatorAccountId;
 @Column(name="input_quantity",nullable=false,precision=14,scale=3) private BigDecimal inputQuantity;
 @Column(name="output_quantity",nullable=false,precision=14,scale=3) private BigDecimal outputQuantity;
 @Column(name="wastage_quantity",nullable=false,precision=14,scale=3) private BigDecimal wastageQuantity;
 @Column(nullable=false,length=20) private String unit;
 @Column(name="recorded_at",nullable=false,updatable=false) private Instant recordedAt=Instant.now();
 protected ProductionStageRecord(){}
 public ProductionStageRecord(UUID job,ProductionStage stage,LocalDate date,String machine,String shift,UUID operator,BigDecimal input,BigDecimal output,BigDecimal waste,String unit){
  if(job==null||stage==null||date==null||operator==null||input==null||output==null||waste==null||unit==null||unit.isBlank())throw new IllegalArgumentException("Stage record fields are required");
  if(input.signum()<0||output.signum()<0||waste.signum()<0)throw new IllegalArgumentException("Stage quantities cannot be negative");
  this.jobCardId=job;this.stage=stage;this.operationDate=date;this.machineReference=machine;this.shiftReference=shift;this.operatorAccountId=operator;this.inputQuantity=input;this.outputQuantity=output;this.wastageQuantity=waste;this.unit=unit;
 }
 public UUID getId(){return id;} public UUID getJobCardId(){return jobCardId;} public ProductionStage getStage(){return stage;} public LocalDate getOperationDate(){return operationDate;} public String getMachineReference(){return machineReference;} public String getShiftReference(){return shiftReference;} public UUID getOperatorAccountId(){return operatorAccountId;} public BigDecimal getInputQuantity(){return inputQuantity;} public BigDecimal getOutputQuantity(){return outputQuantity;} public BigDecimal getWastageQuantity(){return wastageQuantity;} public String getUnit(){return unit;}
}
