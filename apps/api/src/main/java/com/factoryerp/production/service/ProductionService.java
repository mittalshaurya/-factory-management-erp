package com.factoryerp.production.service;
import com.factoryerp.audit.AuditService;
import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.integration.sales.SalesOrderProductionLookup;
import com.factoryerp.integration.quality.ProductionJobCardQualityLookup;
import com.factoryerp.integration.maintenance.MaintenanceMachineAvailabilityLookup;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.production.domain.*;
import com.factoryerp.production.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.util.Map;
import java.util.UUID;
@Service
public class ProductionService {
 private static final String CORRUGATED_WIP_UNIT = "SHEETS";
 private final ProductionJobCardRepository jobs;
 private final CorrugatedWipBalanceRepository balances;
 private final CorrugatedWipMovementRepository movements;
 private final ProductionStageRecordRepository stages;
 private final ProductionBundleRepository bundles;
 private final ProductionReworkRepository reworks;
 private final AuditService audit;
 private final ProductionWarehouseMaterialIssueLookup warehouseMaterialIssues;
 private final SalesOrderProductionLookup salesOrders;
 private final ProductionJobCardQualityLookup qualityCompletion;
 private final ProductionMaterialPlanService materialPlans;
 private final MaintenanceMachineAvailabilityLookup maintenanceMachines;
 public ProductionService(ProductionJobCardRepository jobs,CorrugatedWipBalanceRepository balances,CorrugatedWipMovementRepository movements,ProductionStageRecordRepository stages,ProductionBundleRepository bundles,ProductionReworkRepository reworks,AuditService audit,ProductionWarehouseMaterialIssueLookup warehouseMaterialIssues,SalesOrderProductionLookup salesOrders,ProductionJobCardQualityLookup qualityCompletion,MaintenanceMachineAvailabilityLookup maintenanceMachines,ProductionMaterialPlanService materialPlans){
  this.jobs=jobs;this.balances=balances;this.movements=movements;this.stages=stages;this.bundles=bundles;this.reworks=reworks;this.audit=audit;this.warehouseMaterialIssues=warehouseMaterialIssues;this.salesOrders=salesOrders;this.qualityCompletion=qualityCompletion;this.maintenanceMachines=maintenanceMachines;this.materialPlans=materialPlans;
 }
 @Transactional(readOnly=true) public java.util.List<SalesOrderProductionLookup.ProductionOrderSnapshot> salesOrdersForJobCards(){
  return salesOrders.listOrders();
 }
 @Transactional public ProductionJobCard createJobCard(String number,UUID salesOrderId,BigDecimal planned,UUID actor){
  var order=salesOrders.findOrderForUpdate(salesOrderId)
   .orElseThrow(()->new NotFoundException("Sales Order not found"));
  if("CANCELLED".equalsIgnoreCase(order.status())||"CLOSED".equalsIgnoreCase(order.status()))
   throw new ConflictException("A cancelled or closed Sales Order cannot receive a new Production Job Card.");
  if(order.quantityUnitCode()==null||order.quantityUnitCode().isBlank()||order.quantityUnitCode().length()>20)
   throw new ConflictException("The Sales Order unit code is not supported by Production");
  if(order.specificationSnapshot()==null||order.specificationSnapshot().isBlank())
   throw new ConflictException("The Sales Order has no immutable Box Specification snapshot");
  if(!"BOX".equalsIgnoreCase(order.quantityUnitCode()))
   throw new ConflictException("Production quantity must use BOX because the mapped Finished Good item and BOM are defined per finished box.");
  if(planned==null||planned.signum()<=0)
   throw new IllegalArgumentException("Planned finished-box quantity must be positive.");
  if(planned.compareTo(order.orderQuantity())>0)
   throw new ConflictException("A Production Job Card cannot exceed the Sales Order's remaining unplanned quantity.");
  java.util.List<ProductionJobCard> existingJobs=new java.util.ArrayList<>(jobs.findAllBySalesOrderId(salesOrderId));
  existingJobs.addAll(jobs.findAllBySalesOrderReferenceIgnoreCaseAndSalesOrderIdIsNull(order.salesOrderNumber()));
  if(existingJobs.stream().anyMatch(ProductionJobCard::isSalesOrderReviewRequired))
   throw new ConflictException("Production cannot create another Job Card until all existing Job Cards have reviewed the latest Sales Order amendment.");
  BigDecimal alreadyPlanned=existingJobs.stream()
   .filter(existing->!"CANCELLED".equals(existing.getStatus()))
   .filter(existing->existing.getSalesOrderId()!=null||"BOX".equalsIgnoreCase(existing.getQuantityUnit()))
   .map(ProductionJobCard::getPlannedQuantity).reduce(BigDecimal.ZERO,BigDecimal::add);
  if(alreadyPlanned.add(planned).compareTo(order.orderQuantity())>0)
   throw new ConflictException("Production Job Cards would exceed the Sales Order quantity. Remaining unplanned quantity: "
    +order.orderQuantity().subtract(alreadyPlanned).max(BigDecimal.ZERO).toPlainString()+" BOX.");
  if(order.finishedGoodItemId()==null)
   throw new ConflictException("The Box Specification must be mapped to a controlled Finished Good item before a Production Job Card can be created.");
  materialPlans.validateFinishedGood(order.finishedGoodItemId());
  if(!order.billOfMaterialsConfigured())
   throw new ConflictException("The Box Specification must have a validated Bill of Materials before a Production Job Card can be created.");
  materialPlans.validateBillOfMaterials(order.specificationSnapshot());
  String specificationVersion=order.specificationCode()+"-v"+order.specificationVersionNumber();
  ProductionJobCard job=jobs.save(new ProductionJobCard(number,order.id(),order.salesOrderNumber(),
   order.boxSpecificationVersionId(),order.revisionNumber(),specificationVersion,order.specificationSnapshot(),planned,CORRUGATED_WIP_UNIT));
  // One Sales Order may have multiple Job Cards. Each Job Card snapshots the
  // selected immutable specification version at creation; later Sales amendments
  // do not rewrite this Production record.
  balances.save(new CorrugatedWipBalance(job.getId(),CORRUGATED_WIP_UNIT));
  audit.record(actor,"CREATE","PRODUCTION_JOB_CARD",job.getId(),null,Map.of(),
   Map.of("jobCardNumber",number,"salesOrderId",order.id().toString(),
    "salesOrderReference",order.salesOrderNumber(),
    "salesBoxSpecificationVersionId",order.boxSpecificationVersionId().toString(),
    "finishedGoodItemId",order.finishedGoodItemId().toString(),
    "plannedFinishedBoxQuantity",planned,"finishedBoxUnit","BOX","corrugatedWipUnit",CORRUGATED_WIP_UNIT,"status",job.getStatus()));
  return job;
 }

 @Transactional public UUID transferBufferWip(UUID sourceJobCardId,UUID destinationJobCardId,BigDecimal quantity,String unit,String reason,UUID actor){
  if(sourceJobCardId.equals(destinationJobCardId))throw new IllegalArgumentException("Buffer WIP must be transferred to a different Job Card");
  if(quantity==null||quantity.signum()<=0)throw new IllegalArgumentException("Transfer quantity must be positive");
  if(quantity.stripTrailingZeros().scale()>3)throw new IllegalArgumentException("Transfer quantity cannot exceed three decimal places.");
  if(reason==null||reason.isBlank()||reason.trim().length()>500)throw new IllegalArgumentException("A transfer reason of 1 to 500 characters is required");
  java.util.List<UUID> lockOrder=java.util.stream.Stream.of(sourceJobCardId,destinationJobCardId).sorted().toList();
  java.util.Map<UUID,ProductionJobCard> lockedJobs=new java.util.LinkedHashMap<>();
  for(UUID id:lockOrder)lockedJobs.put(id,jobs.findByIdForUpdate(id).orElseThrow(()->new NotFoundException("Production Job Card not found")));
  ProductionJobCard source=lockedJobs.get(sourceJobCardId);
  ProductionJobCard destination=lockedJobs.get(destinationJobCardId);
  if(!source.isBufferStock())throw new ConflictException("Only WIP designated as general buffer stock can be transferred to another Job Card.");
  if(source.getCancellationHoldId()!=null||destination.getCancellationHoldId()!=null)throw new ConflictException("Buffer WIP transfer is blocked while either Job Card has a cancellation hold.");
  if(source.isSalesOrderReviewRequired()||destination.isSalesOrderReviewRequired())throw new ConflictException("Buffer WIP transfer is blocked while either Job Card awaits Production review of a Sales Order amendment.");
  if("COMPLETED".equals(destination.getStatus())||"CANCELLED".equals(destination.getStatus()))throw new ConflictException("Buffer WIP can only be transferred into an open Job Card.");
  if(!source.getQuantityUnit().equals(unit)||!destination.getQuantityUnit().equals(unit))throw new ConflictException("Source, destination and transfer units must match exactly.");
  if(!java.util.Objects.equals(source.getSalesBoxSpecificationVersionId(),destination.getSalesBoxSpecificationVersionId())
    ||!source.getSpecificationVersion().equals(destination.getSpecificationVersion()))
   throw new ConflictException("Buffer Corrugated WIP can only be transferred between Job Cards using the same immutable Box Specification version.");
  java.util.Map<UUID,CorrugatedWipBalance> lockedBalances=new java.util.LinkedHashMap<>();
  for(UUID id:lockOrder)lockedBalances.put(id,lockedBalance(id));
  CorrugatedWipBalance sourceBalance=lockedBalances.get(sourceJobCardId);
  CorrugatedWipBalance destinationBalance=lockedBalances.get(destinationJobCardId);
  if(sourceBalance.getAvailableQuantity().compareTo(quantity)<0)throw new ConflictException("Buffer WIP transfer exceeds the source Job Card's available balance.");
  BigDecimal sourceBefore=sourceBalance.getAvailableQuantity();
  BigDecimal destinationBefore=destinationBalance.getAvailableQuantity();
  sourceBalance.issue(quantity);
  destinationBalance.receive(quantity);
  UUID transferId=UUID.randomUUID();
  movements.save(new CorrugatedWipMovement(sourceJobCardId,"ADJUSTMENT",quantity,unit,
    "BUFFER_TRANSFER:"+transferId+":OUT",reason.trim(),actor));
  movements.save(new CorrugatedWipMovement(destinationJobCardId,"ADJUSTMENT",quantity,unit,
    "BUFFER_TRANSFER:"+transferId+":IN",reason.trim(),actor));
  audit.record(actor,"BUFFER_WIP_TRANSFERRED","PRODUCTION_WIP_BUFFER_TRANSFER",transferId,reason.trim(),
    Map.of("sourceJobCardId",sourceJobCardId.toString(),"sourceQuantity",sourceBefore.toPlainString()),
    Map.of("destinationJobCardId",destinationJobCardId.toString(),"quantity",quantity.toPlainString(),
      "sourceRemaining",sourceBalance.getAvailableQuantity().toPlainString(),
      "destinationAvailable",destinationBalance.getAvailableQuantity().toPlainString()));
  return transferId;
 }

 @Transactional public ProductionJobCard completeJobCard(UUID jobId,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId)
   .orElseThrow(()->new NotFoundException("Job Card not found"));
  rejectCancellationHold(job);
  if("COMPLETED".equals(job.getStatus()))return job;
  if("CANCELLED".equals(job.getStatus()))throw new ConflictException("Cancelled Job Card cannot be completed");
  if(!"IN_PROGRESS".equals(job.getStatus()))throw new ConflictException("Only an IN_PROGRESS Job Card can receive final completion approval");
  if(!job.isMaterialReady())throw new ConflictException("Job Card must be released for production before final completion");
  long expectedFinishedBoxes=bundles.findByJobCardIdOrderByBundledAtDesc(job.getId()).stream()
   .mapToLong(ProductionBundle::getTotalBoxes).sum();
  if(expectedFinishedBoxes<1)throw new ConflictException("Production has not recorded any finished bundles for this Job Card");
  var quality=qualityCompletion.findCompletionSnapshot(job.getJobCardNumber());
  if(quality.totalBoxes()!=expectedFinishedBoxes){
   throw new ConflictException("Finished-box registration is incomplete: Production recorded "+expectedFinishedBoxes
    +" bundled boxes but Warehouse has registered "+quality.totalBoxes()+". All bundled boxes must be received before final completion.");
  }
  if(!quality.allBoxesApproved()){
   throw new ConflictException("Final completion is blocked by finished-box Quality: total="+quality.totalBoxes()
    +", approved="+quality.approvedBoxes()+", pending/uninspected="+quality.pendingBoxes()
    +", held="+quality.heldBoxes()+", rejected="+quality.rejectedBoxes()
    +". Every finished box must have an APPROVED Quality disposition.");
  }
  job.complete();
  audit.record(actor,"JOB_CARD_COMPLETED","PRODUCTION_JOB_CARD",job.getId(),null,Map.of(),
   Map.of("jobCardNumber",job.getJobCardNumber(),"status",job.getStatus(),
    "finishedBoxes",quality.totalBoxes(),"qualityApprovedBoxes",quality.approvedBoxes()));
  return job;
 }
 @Transactional public void acknowledgeSalesOrderAmendment(UUID jobId,String note,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId)
   .orElseThrow(()->new NotFoundException("Job Card not found"));
  rejectCancellationHold(job);
  if(!job.isSalesOrderReviewRequired())throw new ConflictException("No Sales Order amendment is awaiting review");
  int pending=job.getSalesOrderRevisionPending();
  boolean wasRequired=job.isSalesOrderReviewRequired();
  job.acknowledgeSalesOrderReview(actor,note);
  audit.record(actor,"SALES_ORDER_AMENDMENT_REVIEWED","PRODUCTION_JOB_CARD",jobId,note,
   Map.of("reviewRequired",wasRequired,"pendingRevision",pending),
   Map.of("reviewRequired",false,"reviewedRevision",job.getSalesOrderReviewedRevision(),
    "reviewNote",job.getSalesOrderReviewNote()));
 }
 @Transactional public void confirmMaterialReady(UUID jobId,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  rejectCancellationHold(job);
  if(job.isMaterialReady())throw new ConflictException("Material readiness has already been confirmed for this Job Card");
  if(!"PLANNED".equals(job.getStatus()))throw new ConflictException("Material readiness can only be confirmed while the Job Card is planned");
  ProductionMaterialPlanService.MaterialPlanView plan=materialPlans.getPlan(jobId);
  if(!plan.masterDataValid())throw new ConflictException("Material readiness is blocked because one or more BOM items no longer match active Raw Material Master Data.");
  for(ProductionMaterialPlanService.MaterialRequirementView line:plan.requirements()){
   if(line.remainingToIssue().signum()>0)throw new ConflictException("Material readiness is blocked: "+line.itemCode()+" still requires "+line.remainingToIssue().toPlainString()+" "+line.unitCode()+" from Warehouse.");
   if(line.remainingToIssue().signum()<0)throw new ConflictException("Material readiness is blocked: "+line.itemCode()+" exceeds its approved BOM quantity.");
  }
  var warehouseMovements=warehouseMaterialIssues.listMaterialIssues(jobId);
  long issueCount=warehouseMovements.stream().filter(m->"ISSUE".equals(m.movementType())).count();
  long reversalCount=warehouseMovements.stream().filter(m->"REVERSAL".equals(m.movementType())).count();
  boolean wasReady=job.isMaterialReady();
  job.confirmMaterialReady();
  audit.record(actor,"MATERIAL_READY","PRODUCTION_JOB_CARD",jobId,"Warehouse readiness confirmed",
   Map.of("materialReady",wasReady),
   Map.of("materialReady",true,"warehouseIssueMovementCount",issueCount,"warehouseReversalMovementCount",reversalCount));
 }

 @Transactional(readOnly=true) public java.util.List<ProductionWarehouseMaterialIssueLookup.MaterialIssueSnapshot> materialIssues(UUID jobId){
  findJob(jobId);
  return warehouseMaterialIssues.listMaterialIssues(jobId);
 }
 @Transactional public void receiveCorrugatedWip(UUID jobId,BigDecimal quantity,String unit,String palletReference,String reason,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  if("CANCELLED".equals(job.getStatus()))throw new ConflictException("Cancelled Job Card cannot receive WIP");
  if(!job.isMaterialReady())throw new ConflictException("Job Card is not released for production");
  if(!stages.existsByJobCardIdAndStage(jobId,ProductionStage.CORRUGATION))throw new ConflictException("Corrugation stage must be recorded before WIP receipt");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("WIP unit must match Job Card unit");
  if(destinationMachine==null||destinationMachine.isBlank())throw new IllegalArgumentException("Destination machine is required");
  var machineCondition=maintenanceMachines.findBlockingCondition(destinationMachine);
  if(machineCondition.isPresent())throw new ConflictException("Destination machine '"+destinationMachine.trim()+"' is unavailable: "+machineCondition.get().description());
  CorrugatedWipBalance balance=lockedBalance(jobId);
  if(balance.isCancellationHeld())throw new ConflictException("Corrugated WIP is on Sales Order cancellation hold");
  BigDecimal before=balance.getAvailableQuantity(); balance.receive(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"CORRUGATION_RECEIPT",quantity,unit,palletReference,reason,actor));
  audit.record(actor,"WIP_RECEIVE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional public void issueWip(UUID jobId,BigDecimal quantity,String unit,String destinationMachine,String shift,String reason,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  if("CANCELLED".equals(job.getStatus()))throw new ConflictException("Cancelled Job Card cannot issue WIP");
  if(!job.isMaterialReady())throw new ConflictException("Job Card is not released for production");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("WIP unit must match Job Card unit");
  CorrugatedWipBalance balance=lockedBalance(jobId);
  if(balance.isCancellationHeld())throw new ConflictException("Corrugated WIP is on Sales Order cancellation hold");
  if(quantity==null||quantity.signum()<=0)throw new IllegalArgumentException("Issued WIP quantity must be positive");
  if(balance.getAvailableQuantity().compareTo(quantity)<0)throw new ConflictException("Insufficient corrugated WIP for this issue");
  BigDecimal before=balance.getAvailableQuantity(); balance.issue(quantity);
  CorrugatedWipMovement movement=movements.save(new CorrugatedWipMovement(jobId,"PRINTING_SLOTTING_ISSUE",quantity,unit,destinationMachine+" / "+shift,reason,actor));
  audit.record(actor,"WIP_ISSUE","PRODUCTION_WIP",movement.getId(),reason,Map.of("quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
 }
 @Transactional public CorrugatedWipMovement reverseWipMovement(UUID movementId,String reason,UUID actor){
  CorrugatedWipMovement original=movements.findById(movementId).orElseThrow(()->new NotFoundException("WIP movement not found"));
  jobs.findByIdForUpdate(original.getJobCardId()).orElseThrow(()->new NotFoundException("Job Card not found"));
  if(original.getMovementType().equals("REVERSAL"))throw new ConflictException("A reversal cannot itself be reversed");
  if(!original.getMovementType().equals("CORRUGATION_RECEIPT")&&!original.getMovementType().equals("PRINTING_SLOTTING_ISSUE"))
   throw new ConflictException("Only original WIP receipts and issues can be reversed");
  CorrugatedWipBalance balance=lockedBalance(original.getJobCardId());
  if(balance.isCancellationHeld())throw new ConflictException("Corrugated WIP movements cannot be reversed while a Sales Order cancellation hold is active");
  if(movements.existsByReversalOfMovementId(movementId))throw new ConflictException("This WIP movement has already been reversed");
  if(stages.existsByJobCardIdAndStage(original.getJobCardId(),ProductionStage.PRINTING_SLOTTING))
   throw new ConflictException("Printing/Slotting has been recorded; posted WIP movements can no longer be reversed safely");
  if(original.getMovementType().equals("CORRUGATION_RECEIPT")){
   boolean activeIssue=movements.findByJobCardIdAndMovementType(original.getJobCardId(),"PRINTING_SLOTTING_ISSUE").stream()
    .anyMatch(issue->!movements.existsByReversalOfMovementId(issue.getId()));
   if(activeIssue)throw new ConflictException("Reverse active Printing/Slotting issues before reversing a Corrugation receipt");
  }
  BigDecimal before=balance.getAvailableQuantity();
  if(original.getMovementType().equals("CORRUGATION_RECEIPT")) {
   if(before.compareTo(original.getQuantity())<0)throw new ConflictException("Receipt cannot be reversed because some of its WIP has already been consumed");
   balance.issue(original.getQuantity());
  } else {
   balance.receive(original.getQuantity());
  }
  CorrugatedWipMovement reversal=movements.save(new CorrugatedWipMovement(original.getJobCardId(),"REVERSAL",original.getQuantity(),original.getUnit(),original.getId().toString(),original.getId(),reason,actor));
  audit.record(actor,"WIP_REVERSAL","PRODUCTION_WIP",reversal.getId(),reason,Map.of("originalMovementId",original.getId().toString(),"quantity",before),Map.of("quantity",balance.getAvailableQuantity()));
  return reversal;
 }
 @Transactional(readOnly=true) public BigDecimal currentWip(UUID jobId){return balances.findById(jobId).map(CorrugatedWipBalance::getAvailableQuantity).orElse(BigDecimal.ZERO);}
 @Transactional(readOnly=true) public java.util.List<CorrugatedWipMovement> wipHistory(UUID jobId){return movements.findByJobCardIdOrderByOccurredAtDesc(jobId);}
 @Transactional public ProductionStageRecord recordStage(UUID jobId,ProductionStage stage,java.time.LocalDate date,String machine,String shift,BigDecimal input,BigDecimal output,BigDecimal waste,String unit,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  rejectCancellationHold(job);
  if(!job.isMaterialReady())throw new ConflictException("Job Card is not released for production");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("Stage unit must match Job Card unit");
  if(machine!=null&&!machine.isBlank()){
   var blockingCondition=maintenanceMachines.findBlockingCondition(machine);
   if(blockingCondition.isPresent()){
    var condition=blockingCondition.get();
    throw new ConflictException("Machine '"+machine.trim()+"' is unavailable: "+condition.description()+" Production cannot record this stage until Maintenance resolves the condition.");
   }
  }
  ProductionStage prerequisite=switch(stage){case CORRUGATION->null;case PRINTING_SLOTTING->ProductionStage.CORRUGATION;case PASTING_GLUING->ProductionStage.PRINTING_SLOTTING;case BUNDLING->ProductionStage.PASTING_GLUING;};
  if(prerequisite!=null&&!stages.existsByJobCardIdAndStage(jobId,prerequisite)){
   boolean transferredCorrugatedWip=stage==ProductionStage.PRINTING_SLOTTING
    && movements.findByJobCardIdAndMovementType(jobId,"ADJUSTMENT").stream()
      .anyMatch(m->m.getOperationReference()!=null&&m.getOperationReference().startsWith("BUFFER_TRANSFER:")&&m.getOperationReference().endsWith(":IN"));
   if(!transferredCorrugatedWip)throw new ConflictException("Previous production stage must be recorded first; transferred buffer WIP is accepted as an alternative to a new Corrugation run.");
  }
  if(!ProductionRules.isReconciled(input,output,waste))throw new IllegalArgumentException("Stage input must equal output plus wastage");
  if(stage==ProductionStage.PRINTING_SLOTTING){
   lockedBalance(jobId);
   BigDecimal alreadyProcessed=stages.findByJobCardIdOrderByOperationDateAsc(jobId).stream()
    .filter(s->s.getStage()==ProductionStage.PRINTING_SLOTTING).map(ProductionStageRecord::getInputQuantity)
    .reduce(BigDecimal.ZERO,BigDecimal::add);
   if(alreadyProcessed.add(input).compareTo(activeWipIssueQuantity(jobId))>0)
    throw new ConflictException("Printing/Slotting input exceeds the active corrugated WIP issued to production");
  }
  job.markInProgress();
  ProductionStageRecord record=stages.save(new ProductionStageRecord(jobId,stage,date,machine,shift,actor,input,output,waste,unit));
  audit.record(actor,"STAGE_RECORDED","PRODUCTION_STAGE",record.getId(),null,Map.of(),Map.of("jobCardId",jobId.toString(),"stage",stage.name(),"operationDate",date.toString(),"output",output,"wastage",waste));
  return record;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionStageRecord> stageHistory(UUID jobId){return stages.findByJobCardIdOrderByOperationDateAsc(jobId);}
 @Transactional(readOnly=true) public java.util.List<ProductionStageRecord> dailyOutput(java.time.LocalDate date){return stages.findByOperationDateOrderByStageAscMachineReferenceAsc(date);}
 @Transactional public ProductionBundle recordBundles(UUID jobId,int bundleCount,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  rejectCancellationHold(job);
  if(!"IN_PROGRESS".equals(job.getStatus()))throw new ConflictException("Finished bundles can be recorded only while the Job Card is IN_PROGRESS");
  if(!stages.existsByJobCardIdAndStage(jobId,ProductionStage.PASTING_GLUING))throw new ConflictException("Pasting/Gluing must be recorded before bundling");
  ProductionBundle b=bundles.save(new ProductionBundle(jobId,bundleCount,actor));
  audit.record(actor,"BUNDLES_RECORDED","PRODUCTION_BUNDLE",b.getId(),null,Map.of(),Map.of("jobCardId",jobId.toString(),"bundleCount",bundleCount,"totalBoxes",b.getTotalBoxes()));
  return b;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionBundle> bundleHistory(UUID jobId){return bundles.findByJobCardIdOrderByBundledAtDesc(jobId);}
 @Transactional public ProductionReworkRecord recordRework(UUID jobId,String defect,String hold,BigDecimal quantity,String unit,int pass,String disposition,UUID actor){
  ProductionJobCard job=jobs.findByIdForUpdate(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));
  if("CANCELLED".equals(job.getStatus())||"COMPLETED".equals(job.getStatus())||job.getCancellationHoldId()!=null)throw new ConflictException("Rework cannot be recorded against a closed or cancellation-held Job Card");
  if(!job.getQuantityUnit().equals(unit))throw new IllegalArgumentException("Rework unit must match Job Card unit");
  ProductionReworkRecord r=reworks.save(new ProductionReworkRecord(jobId,defect,hold,quantity,unit,pass,disposition,actor));
  audit.record(actor,"REWORK_RECORDED","PRODUCTION_REWORK",r.getId(),defect,Map.of(),Map.of("jobCardId",jobId.toString(),"quantity",quantity,"pass",pass));
  return r;
 }
 @Transactional(readOnly=true) public java.util.List<ProductionReworkRecord> reworkHistory(UUID jobId){return reworks.findByJobCardIdOrderByRecordedAtDesc(jobId);}

 private BigDecimal activeWipIssueQuantity(UUID jobId){
  java.util.Set<UUID> reversed=movements.findByJobCardIdOrderByOccurredAtDesc(jobId).stream()
   .map(CorrugatedWipMovement::getReversalOfMovementId).filter(java.util.Objects::nonNull)
   .collect(java.util.stream.Collectors.toSet());
  return movements.findByJobCardIdAndMovementType(jobId,"PRINTING_SLOTTING_ISSUE").stream()
   .filter(m->!reversed.contains(m.getId())).map(CorrugatedWipMovement::getQuantity)
   .reduce(BigDecimal.ZERO,BigDecimal::add);
 }
 private static void rejectCancellationHold(ProductionJobCard job){
  if(job.getCancellationHoldId()!=null)throw new ConflictException("Production is paused pending the Production Manager's Sales Order cancellation decision.");
 }
 private ProductionJobCard findJob(UUID jobId){return jobs.findById(jobId).orElseThrow(()->new NotFoundException("Job Card not found"));}
 private CorrugatedWipBalance lockedBalance(UUID jobId){return balances.findLocked(jobId).orElseThrow(()->new ConflictException("Corrugated WIP balance is not initialized"));}
}
