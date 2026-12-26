package com.factoryerp.production.controller;
import com.factoryerp.production.domain.*;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import com.factoryerp.production.service.ProductionService;
import com.factoryerp.production.service.ProductionMaterialPlanService;
import com.factoryerp.security.ErpPrincipal;
import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.sales.service.SalesOrderCancellationService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/production")
public class ProductionController {
 private final ProductionService service; private final ProductionJobCardRepository jobs; private final SalesOrderCancellationService cancellations; private final ProductionMaterialPlanService materialPlans; private final MachineRegistryLookup machineRegistry; private final com.factoryerp.production.service.ProductionMaterialConsumptionService materialConsumptions;
 public ProductionController(ProductionService service,ProductionJobCardRepository jobs,SalesOrderCancellationService cancellations,ProductionMaterialPlanService materialPlans,MachineRegistryLookup machineRegistry,com.factoryerp.production.service.ProductionMaterialConsumptionService materialConsumptions){this.service=service;this.jobs=jobs;this.cancellations=cancellations;this.materialPlans=materialPlans;this.machineRegistry=machineRegistry;this.materialConsumptions=materialConsumptions;}
 private UUID actor(Authentication auth,String permission){
  if(auth==null||auth.getPrincipal()==null||!(auth.getPrincipal() instanceof ErpPrincipal p))throw new org.springframework.security.access.AccessDeniedException("Authenticated ERP account required");
  if(p.getAuthorities().stream().noneMatch(a->a.getAuthority().equals(permission)))throw new org.springframework.security.access.AccessDeniedException("Missing permission: "+permission);
  return p.getAccountId();
 }
 @PostMapping("/sales-order-cancellations/{cancellationId}/decision")
 public SalesOrderCancellationService.ProductionDecisionView decideSalesOrderCancellation(
         @PathVariable UUID cancellationId, @Valid @RequestBody ProductionCancellationDecision request,
         Authentication auth) {
  UUID manager=actor(auth,"production:sales-order-cancellation:decide");
  return cancellations.decideProductionOutcome(cancellationId,request.decision(),request.decisionNote(),manager);
 }
 @PostMapping("/job-cards") @ResponseStatus(HttpStatus.CREATED)
 public JobCardView create(@Valid @RequestBody CreateJobCard request,Authentication auth){
  UUID id=actor(auth,"production:job-cards:manage");
  return JobCardView.of(service.createJobCard(request.jobCardNumber(),request.salesOrderId(),request.plannedQuantity(),id));
 }
 @GetMapping("/job-cards") public List<JobCardView> list(Authentication auth){actor(auth,"production:read");return jobs.findAll().stream().map(JobCardView::of).toList();}
 @GetMapping("/machines") public List<MachineRegistryLookup.MachineSnapshot> machines(Authentication auth){
  actor(auth,"production:read");
  return machineRegistry.listActive();
 }
 @PostMapping("/job-cards/{id}/complete") public JobCardView complete(@PathVariable UUID id,Authentication auth){actor(auth,"production:job-cards:manage");materialConsumptions.assertAllIssuesReconciled(id);return JobCardView.of(service.completeJobCard(id,actor(auth,"production:job-cards:manage")));}
 @GetMapping("/sales-orders") public List<SalesOrderOptionView> salesOrders(Authentication auth){
  actor(auth,"production:job-cards:manage");
  return service.salesOrdersForJobCards().stream().map(o->new SalesOrderOptionView(o.id(),o.salesOrderNumber(),o.customerName(),o.boxSpecificationVersionId(),o.specificationCode(),o.specificationName(),o.specificationVersionNumber(),o.orderQuantity(),o.quantityUnitCode(),o.dueDate(),o.status())).toList();
 }
 @PostMapping("/job-cards/{id}/buffer-wip-transfers") @ResponseStatus(HttpStatus.CREATED)
 public BufferWipTransferView transferBufferWip(@PathVariable UUID id,@Valid @RequestBody BufferWipTransferInput request,Authentication auth){
  UUID transferId=service.transferBufferWip(id,request.destinationJobCardId(),request.quantity(),request.unit(),request.reason(),actor(auth,"production:wip:buffer-transfer"));
  return new BufferWipTransferView(transferId,id,request.destinationJobCardId(),request.quantity(),request.unit());
 }
 @GetMapping("/job-cards/{id}/material-plan")
 public ProductionMaterialPlanService.MaterialPlanView materialPlan(@PathVariable UUID id,Authentication auth){
  actor(auth,"production:read");
  return materialPlans.getPlan(id);
 }
 @PostMapping("/job-cards/{id}/material-consumptions") @ResponseStatus(HttpStatus.CREATED)
 public com.factoryerp.production.service.ProductionMaterialConsumptionService.ConsumptionView recordMaterialConsumption(
         @PathVariable UUID id,@Valid @RequestBody MaterialConsumptionInput request,Authentication auth){
  return materialConsumptions.record(id,request.issueMovementId(),request.consumedQuantity(),request.wastageQuantity(),request.reason(),actor(auth,"production:material:consume"));
 }
 @GetMapping("/job-cards/{id}/material-consumptions")
 public List<com.factoryerp.production.service.ProductionMaterialConsumptionService.ConsumptionView> materialConsumptions(
         @PathVariable UUID id,Authentication auth){actor(auth,"production:read");return materialConsumptions.list(id);}
 @GetMapping("/job-cards/{id}/material-issues")
 public List<com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup.MaterialIssueSnapshot> materialIssues(@PathVariable UUID id,Authentication auth){
  actor(auth,"production:read");
  return service.materialIssues(id);
 }
 @PostMapping("/job-cards/{id}/sales-order-review") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void acknowledgeSalesOrderReview(@PathVariable UUID id,@Valid @RequestBody SalesOrderReviewInput request,Authentication auth){
  service.acknowledgeSalesOrderAmendment(id,request.reviewNote(),actor(auth,"production:job-cards:manage"));
 }
 @PostMapping("/job-cards/{id}/material-ready") @ResponseStatus(HttpStatus.NO_CONTENT) public void ready(@PathVariable UUID id,Authentication auth){service.confirmMaterialReady(id,actor(auth,"production:job-cards:manage"));}
 @PostMapping("/job-cards/{id}/corrugated-wip/receive") @ResponseStatus(HttpStatus.NO_CONTENT) public void receive(@PathVariable UUID id,@Valid @RequestBody WipReceipt r,Authentication auth){service.receiveCorrugatedWip(id,r.quantity(),r.unit(),r.palletReference(),r.reason(),actor(auth,"production:wip:issue"));}
 @PostMapping("/job-cards/{id}/corrugated-wip/issue") @ResponseStatus(HttpStatus.NO_CONTENT) public void issue(@PathVariable UUID id,@Valid @RequestBody WipIssue r,Authentication auth){
  String destinationMachine=r.destinationMachine();
  if(r.destinationMachineId()!=null){
   var machine=machineRegistry.findById(r.destinationMachineId()).orElseThrow(()->new NotFoundException("Machine not found."));
   if(!machine.active())throw new ConflictException("WIP cannot be issued to an inactive machine.");
   if(destinationMachine!=null&&!destinationMachine.isBlank()&&!machine.machineCode().equalsIgnoreCase(destinationMachine.trim()))
    throw new ConflictException("Machine ID and destination machine reference do not match.");
   destinationMachine=machine.machineCode();
  }
  if(destinationMachine==null||destinationMachine.isBlank())throw new IllegalArgumentException("Select a registered machine or provide a legacy destination machine reference.");
  service.issueWip(id,r.quantity(),r.unit(),destinationMachine,r.shiftReference(),r.reason(),actor(auth,"production:wip:issue"));
 }
 @PostMapping("/corrugated-wip/movements/{movementId}/reverse") @ResponseStatus(HttpStatus.CREATED)
 public WipMovementView reverseWip(@PathVariable UUID movementId,@Valid @RequestBody WipReversal request,Authentication auth){
  CorrugatedWipMovement x=service.reverseWipMovement(movementId,request.reason(),actor(auth,"production:wip:issue"));
  return WipMovementView.of(x);
 }
 @GetMapping("/job-cards/{id}/corrugated-wip") public WipView wip(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return new WipView(id,service.currentWip(id),service.wipHistory(id));}
 @PostMapping("/job-cards/{id}/stage-runs") @ResponseStatus(HttpStatus.CREATED) public StageView stage(@PathVariable UUID id,@Valid @RequestBody StageInput r,Authentication auth){
  UUID actorId=actor(auth,"production:stage:record");
  String machineReference=r.machineReference();
  if(r.machineId()!=null){
   var machine=machineRegistry.findById(r.machineId()).orElseThrow(()->new NotFoundException("Machine not found."));
   if(!machine.active())throw new ConflictException("Production cannot record a stage against an inactive machine.");
   if(machineReference!=null&&!machineReference.isBlank()&&!machine.machineCode().equalsIgnoreCase(machineReference.trim()))
    throw new ConflictException("Machine ID and machine reference do not identify the same registered machine.");
   machineReference=machine.machineCode();
  }
  if(machineReference==null||machineReference.isBlank())
   throw new IllegalArgumentException("Select a registered machine or provide a legacy machine reference.");
  ProductionStageRecord x=service.recordStage(id,r.stage(),r.operationDate(),machineReference,r.shiftReference(),r.inputQuantity(),r.outputQuantity(),r.wastageQuantity(),r.unit(),actorId);
  return new StageView(x.getId(),x.getStage(),x.getOperationDate(),x.getOutputQuantity(),x.getWastageQuantity(),x.getUnit());
 }
 @GetMapping("/reports/daily-output") public DailyOutputView dailyOutput(@RequestParam LocalDate date,Authentication auth){
  actor(auth,"production:read");
  List<ProductionStageRecord> records=service.dailyOutput(date);
  java.util.Map<String,DailyTotals> totals=new java.util.LinkedHashMap<>();
  for(ProductionStageRecord x:records){
   String key=x.getStage().name()+"|"+x.getUnit();
   DailyTotals old=totals.get(key);
   totals.put(key,old==null
    ?new DailyTotals(x.getStage(),x.getUnit(),x.getInputQuantity(),x.getOutputQuantity(),x.getWastageQuantity())
    :new DailyTotals(x.getStage(),x.getUnit(),old.input().add(x.getInputQuantity()),old.output().add(x.getOutputQuantity()),old.wastage().add(x.getWastageQuantity())));
  }
  List<DailyOutputRow> rows=records.stream().map(x->new DailyOutputRow(x.getId(),x.getJobCardId(),x.getStage(),x.getOperationDate(),x.getMachineReference(),x.getShiftReference(),x.getOperatorAccountId(),x.getInputQuantity(),x.getOutputQuantity(),x.getWastageQuantity(),x.getUnit())).toList();
  return new DailyOutputView(date,rows,List.copyOf(totals.values()));
 }
 @GetMapping("/job-cards/{id}/stage-runs") public List<StageView> stages(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return service.stageHistory(id).stream().map(x->new StageView(x.getId(),x.getStage(),x.getOperationDate(),x.getOutputQuantity(),x.getWastageQuantity(),x.getUnit())).toList();}
 @PostMapping("/job-cards/{id}/bundles") @ResponseStatus(HttpStatus.CREATED) public BundleView bundles(@PathVariable UUID id,@Valid @RequestBody BundleInput r,Authentication auth){ProductionBundle b=service.recordBundles(id,r.bundleCount(),actor(auth,"production:stage:record"));return new BundleView(b.getId(),b.getBundleCount(),b.getTotalBoxes());}
 @GetMapping("/job-cards/{id}/bundles") public List<BundleView> bundleHistory(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return service.bundleHistory(id).stream().map(b->new BundleView(b.getId(),b.getBundleCount(),b.getTotalBoxes())).toList();}
 @PostMapping("/job-cards/{id}/rework") @ResponseStatus(HttpStatus.CREATED) public ReworkView rework(@PathVariable UUID id,@Valid @RequestBody ReworkInput r,Authentication auth){ProductionReworkRecord x=service.recordRework(id,r.defectReference(),r.qualityHoldReference(),r.affectedQuantity(),r.unit(),r.passNumber(),r.qualityDispositionReference(),actor(auth,"production:rework:record"));return new ReworkView(x.getId(),x.getJobCardId(),x.getDefectReference(),x.getAffectedQuantity(),x.getUnit(),x.getPassNumber(),x.getQualityDispositionReference());}
 @GetMapping("/job-cards/{id}/rework") public List<ReworkView> reworkHistory(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return service.reworkHistory(id).stream().map(x->new ReworkView(x.getId(),x.getJobCardId(),x.getDefectReference(),x.getAffectedQuantity(),x.getUnit(),x.getPassNumber(),x.getQualityDispositionReference())).toList();}
 public record MaterialConsumptionInput(@NotNull UUID issueMovementId,@NotNull @DecimalMin("0.0") @Digits(integer=14,fraction=6) BigDecimal consumedQuantity,@NotNull @DecimalMin("0.0") @Digits(integer=14,fraction=6) BigDecimal wastageQuantity,@NotBlank @Size(max=500) String reason){}
 public record BufferWipTransferInput(@NotNull UUID destinationJobCardId,@NotNull @DecimalMin("0.000001") @Digits(integer=11,fraction=3) BigDecimal quantity,@NotBlank @Size(max=20) String unit,@NotBlank @Size(max=500) String reason){}
 public record BufferWipTransferView(UUID transferId,UUID sourceJobCardId,UUID destinationJobCardId,BigDecimal quantity,String unit){}
 public record ProductionCancellationDecision(@NotBlank @Pattern(regexp="STOP_AND_TRANSFER_TO_BUFFER|CONTINUE_AS_BUFFER_STOCK") String decision,@NotBlank @Size(max=500) String decisionNote){}
 public record CreateJobCard(@NotBlank @Size(max=40) String jobCardNumber,@NotNull UUID salesOrderId,@NotNull @DecimalMin("0.001") @Digits(integer=11,fraction=3) BigDecimal plannedQuantity){}
 public record SalesOrderReviewInput(@NotBlank @Size(max=500) String reviewNote){}
 public record SalesOrderOptionView(UUID id,String salesOrderNumber,String customerName,UUID boxSpecificationVersionId,String specificationCode,String specificationName,int specificationVersionNumber,BigDecimal orderQuantity,String quantityUnitCode,LocalDate dueDate,String status){}
 public record WipReceipt(@NotNull @DecimalMin("0.001") @Digits(integer=11,fraction=3) BigDecimal quantity,@NotBlank @Size(max=20) String unit,@Size(max=80) String palletReference,@NotBlank @Size(max=500) String reason){}
 public record WipIssue(@NotNull @DecimalMin("0.001") @Digits(integer=11,fraction=3) BigDecimal quantity,@NotBlank @Size(max=20) String unit,@Size(max=80) String destinationMachine,UUID destinationMachineId,@NotBlank @Size(max=80) String shiftReference,@NotBlank @Size(max=500) String reason){}
 public record WipReversal(@NotBlank @Size(max=500) String reason){}
 public record StageInput(@NotNull ProductionStage stage,@NotNull LocalDate operationDate,@Size(max=80) String machineReference,UUID machineId,@Size(max=80) String shiftReference,@NotNull @DecimalMin("0.000") @Digits(integer=11,fraction=3) BigDecimal inputQuantity,@NotNull @DecimalMin("0.000") @Digits(integer=11,fraction=3) BigDecimal outputQuantity,@NotNull @DecimalMin("0.000") @Digits(integer=11,fraction=3) BigDecimal wastageQuantity,@NotBlank @Size(max=20) String unit){}
 public record BundleInput(@Min(1) @Max(85899345) int bundleCount){}
 public record ReworkInput(@NotBlank @Size(max=80) String defectReference,@Size(max=80) String qualityHoldReference,@NotNull @DecimalMin("0.001") @Digits(integer=11,fraction=3) BigDecimal affectedQuantity,@NotBlank @Size(max=20) String unit,@Min(1) int passNumber,@Size(max=80) String qualityDispositionReference){}
 public record JobCardView(UUID id,String jobCardNumber,UUID salesOrderId,String salesOrderReference,UUID salesBoxSpecificationVersionId,String specificationVersion,int salesOrderRevisionAtCreation,int salesOrderReviewedRevision,Integer salesOrderRevisionPending,boolean salesOrderReviewRequired,java.time.Instant salesOrderReviewedAt,UUID salesOrderReviewedBy,String salesOrderReviewNote,BigDecimal plannedQuantity,String plannedQuantityUnit,String quantityUnit,boolean materialReady,String status,boolean bufferStock,UUID cancellationHoldId){static JobCardView of(ProductionJobCard j){return new JobCardView(j.getId(),j.getJobCardNumber(),j.getSalesOrderId(),j.getSalesOrderReference(),j.getSalesBoxSpecificationVersionId(),j.getSpecificationVersion(),j.getSalesOrderRevisionAtCreation(),j.getSalesOrderReviewedRevision(),j.getSalesOrderRevisionPending(),j.isSalesOrderReviewRequired(),j.getSalesOrderReviewedAt(),j.getSalesOrderReviewedBy(),j.getSalesOrderReviewNote(),j.getPlannedQuantity(),j.getSalesOrderId()==null?j.getQuantityUnit():"BOX",j.getQuantityUnit(),j.isMaterialReady(),j.getStatus(),j.isBufferStock(),j.getCancellationHoldId());}}
 public record StageView(UUID id,ProductionStage stage,LocalDate operationDate,BigDecimal outputQuantity,BigDecimal wastageQuantity,String unit){}
 public record DailyOutputRow(UUID stageRecordId,UUID jobCardId,ProductionStage stage,LocalDate operationDate,String machineReference,String shiftReference,UUID operatorAccountId,BigDecimal inputQuantity,BigDecimal outputQuantity,BigDecimal wastageQuantity,String unit){}
 public record DailyTotals(ProductionStage stage,String unit,BigDecimal input,BigDecimal output,BigDecimal wastage){}
 public record DailyOutputView(LocalDate operationDate,List<DailyOutputRow> records,List<DailyTotals> totals){}
 public record WipView(UUID jobCardId,BigDecimal availableQuantity,List<CorrugatedWipMovement> movements){}
 public record WipMovementView(UUID id,UUID jobCardId,String movementType,BigDecimal quantity,String unit,UUID reversalOfMovementId,String reason){static WipMovementView of(CorrugatedWipMovement x){return new WipMovementView(x.getId(),x.getJobCardId(),x.getMovementType(),x.getQuantity(),x.getUnit(),x.getReversalOfMovementId(),x.getReason());}}
 public record BundleView(UUID id,int bundleCount,int totalBoxes){}
 public record ReworkView(UUID id,UUID jobCardId,String defectReference,BigDecimal affectedQuantity,String unit,int passNumber,String qualityDispositionReference){}
}
