package com.factoryerp.production.controller;
import com.factoryerp.production.domain.*;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import com.factoryerp.production.service.ProductionService;
import com.factoryerp.security.ErpPrincipal;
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
 private final ProductionService service; private final ProductionJobCardRepository jobs;
 public ProductionController(ProductionService service,ProductionJobCardRepository jobs){this.service=service;this.jobs=jobs;}
 private UUID actor(Authentication auth,String permission){
  if(auth==null||auth.getPrincipal()==null||!(auth.getPrincipal() instanceof ErpPrincipal p))throw new org.springframework.security.access.AccessDeniedException("Authenticated ERP account required");
  if(p.getAuthorities().stream().noneMatch(a->a.getAuthority().equals(permission)))throw new org.springframework.security.access.AccessDeniedException("Missing permission: "+permission);
  return p.getAccountId();
 }
 @PostMapping("/job-cards") @ResponseStatus(HttpStatus.CREATED)
 public JobCardView create(@Valid @RequestBody CreateJobCard request,Authentication auth){
  UUID id=actor(auth,"production:job-cards:manage");
  ProductionJobCard job=service.createJobCard(request.jobCardNumber(),request.salesOrderReference(),request.specificationVersion(),request.specificationSnapshot(),request.plannedQuantity(),request.quantityUnit(),id);
  return JobCardView.of(job);
 }
 @GetMapping("/job-cards")
 public List<JobCardView> list(Authentication auth){actor(auth,"production:read");return jobs.findAll().stream().map(JobCardView::of).toList();}
 @PostMapping("/job-cards/{id}/material-ready")
 @ResponseStatus(HttpStatus.NO_CONTENT) public void ready(@PathVariable UUID id,Authentication auth){service.confirmMaterialReady(id,actor(auth,"production:job-cards:manage"));}
 @PostMapping("/job-cards/{id}/corrugated-wip/receive")
 @ResponseStatus(HttpStatus.NO_CONTENT) public void receive(@PathVariable UUID id,@Valid @RequestBody WipReceipt request,Authentication auth){service.receiveCorrugatedWip(id,request.quantity(),request.unit(),request.palletReference(),request.reason(),actor(auth,"production:wip:issue"));}
 @PostMapping("/job-cards/{id}/corrugated-wip/issue")
 @ResponseStatus(HttpStatus.NO_CONTENT) public void issue(@PathVariable UUID id,@Valid @RequestBody WipIssue request,Authentication auth){service.issueWip(id,request.quantity(),request.unit(),request.destinationMachine(),request.shiftReference(),request.reason(),actor(auth,"production:wip:issue"));}
 @GetMapping("/job-cards/{id}/corrugated-wip")
 public WipView wip(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return new WipView(id,service.currentWip(id),service.wipHistory(id));}
 @PostMapping("/job-cards/{id}/stage-runs")
 @ResponseStatus(HttpStatus.CREATED) public StageView stage(@PathVariable UUID id,@Valid @RequestBody StageInput request,Authentication auth){
  ProductionStageRecord r=service.recordStage(id,request.stage(),request.operationDate(),request.machineReference(),request.shiftReference(),request.inputQuantity(),request.outputQuantity(),request.wastageQuantity(),request.unit(),actor(auth,"production:stage:record"));
  return new StageView(r.getId(),r.getStage(),r.getOperationDate(),r.getOutputQuantity(),r.getWastageQuantity(),r.getUnit());
 }
 @GetMapping("/job-cards/{id}/stage-runs")
 public List<StageView> stages(@PathVariable UUID id,Authentication auth){actor(auth,"production:read");return service.stageHistory(id).stream().map(r->new StageView(r.getId(),r.getStage(),r.getOperationDate(),r.getOutputQuantity(),r.getWastageQuantity(),r.getUnit())).toList();}
 public record CreateJobCard(@NotBlank String jobCardNumber,@NotBlank String salesOrderReference,@NotBlank String specificationVersion,@NotBlank String specificationSnapshot,@NotNull @DecimalMin("0.001") BigDecimal plannedQuantity,@NotBlank String quantityUnit){}
 public record WipReceipt(@NotNull @DecimalMin("0.001") BigDecimal quantity,@NotBlank String unit,String palletReference,@NotBlank String reason){}
 public record WipIssue(@NotNull @DecimalMin("0.001") BigDecimal quantity,@NotBlank String unit,@NotBlank String destinationMachine,@NotBlank String shiftReference,@NotBlank String reason){}
 public record StageInput(@NotNull ProductionStage stage,@NotNull LocalDate operationDate,String machineReference,String shiftReference,@NotNull @DecimalMin("0.000") BigDecimal inputQuantity,@NotNull @DecimalMin("0.000") BigDecimal outputQuantity,@NotNull @DecimalMin("0.000") BigDecimal wastageQuantity,@NotBlank String unit){}
 public record JobCardView(UUID id,String jobCardNumber,String salesOrderReference,String specificationVersion,BigDecimal plannedQuantity,String quantityUnit,boolean materialReady,String status){static JobCardView of(ProductionJobCard j){return new JobCardView(j.getId(),j.getJobCardNumber(),j.getSalesOrderReference(),j.getSpecificationVersion(),j.getPlannedQuantity(),j.getQuantityUnit(),j.isMaterialReady(),j.getStatus());}}
 public record StageView(UUID id,ProductionStage stage,LocalDate operationDate,BigDecimal outputQuantity,BigDecimal wastageQuantity,String unit){}
 public record WipView(UUID jobCardId,BigDecimal availableQuantity,List<CorrugatedWipMovement> movements){}
}
