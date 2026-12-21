package com.factoryerp.production.service;
import com.factoryerp.audit.AuditService;
import com.factoryerp.production.domain.*;
import com.factoryerp.production.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.util.Map;
import java.util.UUID;
@Service
public class ProductionService {
 private final ProductionJobCardRepository jobs;
 private final CorrugatedWipBalanceRepository balances;
 private final CorrugatedWipMovementRepository movements;
 private final ProductionStageRecordRepository stages;
 private final AuditService audit;
 public ProductionService(ProductionJobCardRepository jobs,CorrugatedWipBalanceRepository balances,CorrugatedWipMovementRepository movements,ProductionStageRecordRepository stages,AuditService audit){
  this.jobs=jobs;this.balances=balances;this.movements=movements;this.stages=stages;this.audit=audit;
 }
 @Transactional public ProductionJobCard createJobCard(String number,String order,String specVersion,String snapshot,BigDecimal planned,String unit,UUID actor){
  ProductionJobCard job=jobs.save(new ProductionJobCard(number,order,specVersion,snapshot,planned,unit));
  audit.record(actor,"CREATE","PRODUCTION_JOB_CARD",job.getId(),null,Map.of(),Map.of("jobCardNumber",number,"salesOrderReference",order,"status",job.getStatus()));
  return job;
 }
 @Transactional public void confirmMaterialReady(UUID jobId,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  job.confirmMaterialReady();
  audit.record(actor,"MATERIAL_READY","PRODUCTION_JOB_CARD",jobId,"Warehouse readiness confirmed",Map.of("materialReady",false),Map.of("materialReady",true));
 }
 @Transactional public void receiveCorrugatedWip(UUID jobId,BigDecimal quantity,String unit,String palletReference,String reason,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  if(!job.isMaterialReady())throw new IllegalStateException("Job Card is not released for production");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("WIP unit must match Job Card unit");
  CorrugatedWipBalance balance=balances.findLocked(jobId).orElseGet(()->balances.save(new CorrugatedWipBalance(jobId,unit)));
  balance.receive(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"CORRUGATION_RECEIPT",quantity,unit,palletReference,reason,actor));
  audit.record(actor,"WIP_RECEIVE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",balance.getAvailableQuantity().subtract(quantity)),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional public void issueWip(UUID jobId,BigDecimal quantity,String unit,String destinationMachine,String shift,String reason,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("WIP unit must match Job Card unit");
  CorrugatedWipBalance balance=balances.findLocked(jobId).orElseThrow(()->new IllegalArgumentException("No corrugated WIP is available"));
  BigDecimal before=balance.getAvailableQuantity();
  balance.issue(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"PRINTING_SLOTTING_ISSUE",quantity,unit,destinationMachine+" / "+shift,reason,actor));
  audit.record(actor,"WIP_ISSUE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional(readOnly=true) public BigDecimal currentWip(UUID jobId){return balances.findById(jobId).map(CorrugatedWipBalance::getAvailableQuantity).orElse(BigDecimal.ZERO);}
 @Transactional(readOnly=true) public java.util.List<CorrugatedWipMovement> wipHistory(UUID jobId){return movements.findByJobCardIdOrderByOccurredAtDesc(jobId);}
 @Transactional public ProductionStageRecord recordStage(UUID jobId,ProductionStage stage,java.time.LocalDate date,String machine,String shift,BigDecimal input,BigDecimal output,BigDecimal waste,String unit,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  if(!job.isMaterialReady())throw new IllegalStateException("Job Card is not released for production");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("Stage unit must match Job Card unit");
  if(!ProductionRules.isReconciled(input,output,waste))throw new IllegalArgumentException("Stage input must equal output plus wastage");
  ProductionStageRecord record=stages.save(new ProductionStageRecord(jobId,stage,date,machine,shift,actor,input,output,waste,unit));
  audit.record(actor,"STAGE_RECORDED","PRODUCTION_STAGE",record.getId(),null,Map.of(),Map.of("jobCardId",jobId.toString(),"stage",stage.name(),"operationDate",date.toString(),"output",output,"wastage",waste));
  return record;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionStageRecord> stageHistory(UUID jobId){return stages.findByJobCardIdOrderByOperationDateAsc(jobId);}
}
