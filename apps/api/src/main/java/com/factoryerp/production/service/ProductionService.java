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
 private final ProductionBundleRepository bundles;
 private final ProductionReworkRepository reworks;
 private final AuditService audit;
 public ProductionService(ProductionJobCardRepository jobs,CorrugatedWipBalanceRepository balances,CorrugatedWipMovementRepository movements,ProductionStageRecordRepository stages,ProductionBundleRepository bundles,ProductionReworkRepository reworks,AuditService audit){
  this.jobs=jobs;this.balances=balances;this.movements=movements;this.stages=stages;this.bundles=bundles;this.reworks=reworks;this.audit=audit;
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
  BigDecimal before=balance.getAvailableQuantity(); balance.receive(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"CORRUGATION_RECEIPT",quantity,unit,palletReference,reason,actor));
  audit.record(actor,"WIP_RECEIVE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional public void issueWip(UUID jobId,BigDecimal quantity,String unit,String destinationMachine,String shift,String reason,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("WIP unit must match Job Card unit");
  CorrugatedWipBalance balance=balances.findLocked(jobId).orElseThrow(()->new IllegalArgumentException("No corrugated WIP is available"));
  BigDecimal before=balance.getAvailableQuantity(); balance.issue(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"PRINTING_SLOTTING_ISSUE",quantity,unit,destinationMachine+" / "+shift,reason,actor));
  audit.record(actor,"WIP_ISSUE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional(readOnly=true) public BigDecimal currentWip(UUID jobId){return balances.findById(jobId).map(CorrugatedWipBalance::getAvailableQuantity).orElse(BigDecimal.ZERO);}
 @Transactional(readOnly=true) public java.util.List<CorrugatedWipMovement> wipHistory(UUID jobId){return movements.findByJobCardIdOrderByOccurredAtDesc(jobId);}
 @Transactional public ProductionStageRecord recordStage(UUID jobId,ProductionStage stage,java.time.LocalDate date,String machine,String shift,BigDecimal input,BigDecimal output,BigDecimal waste,String unit,UUID actor){
  ProductionJobCard job=jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  if(!job.isMaterialReady())throw new IllegalStateException("Job Card is not released for production");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("Stage unit must match Job Card unit");
  ProductionStage prerequisite=switch(stage){case CORRUGATION->null;case PRINTING_SLOTTING->ProductionStage.CORRUGATION;case PASTING_GLUING->ProductionStage.PRINTING_SLOTTING;case BUNDLING->ProductionStage.PASTING_GLUING;};
  if(prerequisite!=null&&!stages.existsByJobCardIdAndStage(jobId,prerequisite))throw new IllegalStateException("Previous production stage must be recorded first");
  if(!ProductionRules.isReconciled(input,output,waste))throw new IllegalArgumentException("Stage input must equal output plus wastage");
  job.markInProgress();
  ProductionStageRecord record=stages.save(new ProductionStageRecord(jobId,stage,date,machine,shift,actor,input,output,waste,unit));
  audit.record(actor,"STAGE_RECORDED","PRODUCTION_STAGE",record.getId(),null,Map.of(),Map.of("jobCardId",jobId.toString(),"stage",stage.name(),"operationDate",date.toString(),"output",output,"wastage",waste));
  return record;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionStageRecord> stageHistory(UUID jobId){return stages.findByJobCardIdOrderByOperationDateAsc(jobId);}
 @Transactional public ProductionBundle recordBundles(UUID jobId,int bundleCount,UUID actor){
  jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  ProductionBundle b=bundles.save(new ProductionBundle(jobId,bundleCount,actor));
  audit.record(actor,"BUNDLES_RECORDED","PRODUCTION_BUNDLE",b.getId(),null,Map.of(),Map.of("jobCardId",jobId.toString(),"bundleCount",bundleCount,"totalBoxes",b.getTotalBoxes()));
  return b;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionBundle> bundleHistory(UUID jobId){return bundles.findByJobCardIdOrderByBundledAtDesc(jobId);}
 @Transactional public ProductionReworkRecord recordRework(UUID jobId,String defect,String hold,BigDecimal quantity,String unit,int pass,String disposition,UUID actor){
  jobs.findById(jobId).orElseThrow(()->new IllegalArgumentException("Job Card not found"));
  ProductionReworkRecord r=reworks.save(new ProductionReworkRecord(jobId,defect,hold,quantity,unit,pass,disposition,actor));
  audit.record(actor,"REWORK_RECORDED","PRODUCTION_REWORK",r.getId(),defect,Map.of(),Map.of("jobCardId",jobId.toString(),"quantity",quantity,"pass",pass));
  return r;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionReworkRecord> reworkHistory(UUID jobId){return reworks.findByJobCardIdOrderByRecordedAtDesc(jobId);}
}
