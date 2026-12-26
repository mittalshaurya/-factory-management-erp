package com.factoryerp.production.service;
import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
@Service
public class ProductionMaterialConsumptionService {
 private final JdbcTemplate jdbc; private final ProductionJobCardRepository jobs;
 private final ProductionWarehouseMaterialIssueLookup warehouse; private final AuditService audit;
 public ProductionMaterialConsumptionService(JdbcTemplate jdbc,ProductionJobCardRepository jobs,ProductionWarehouseMaterialIssueLookup warehouse,AuditService audit){this.jdbc=jdbc;this.jobs=jobs;this.warehouse=warehouse;this.audit=audit;}
 @Transactional public ConsumptionView record(UUID jobCardId,UUID issueMovementId,BigDecimal consumed,BigDecimal wastage,String reason,UUID actorId){
  ProductionJobCard job=jobs.findByIdForUpdate(jobCardId).orElseThrow(()->new NotFoundException("Production Job Card not found."));
  if(!job.isMaterialReady()||!"IN_PROGRESS".equals(job.getStatus())||job.getCancellationHoldId()!=null||job.isSalesOrderReviewRequired())throw new ConflictException("Material consumption can be reconciled only on an active IN_PROGRESS Job Card released for production.");
  if(consumed==null||wastage==null||consumed.signum()<0||wastage.signum()<0||consumed.scale()>6||wastage.scale()>6)throw new IllegalArgumentException("Consumed and wastage quantities must be non-negative and use at most six decimal places.");
  String note=reason==null?"":reason.trim();if(note.isEmpty()||note.length()>500)throw new IllegalArgumentException("A reason of 1 to 500 characters is required.");
  var movements=warehouse.listMaterialIssues(jobCardId);
  var reversed=movements.stream().filter(m->"REVERSAL".equals(m.movementType())).map(ProductionWarehouseMaterialIssueLookup.MaterialIssueSnapshot::reversalOfMovementId).filter(java.util.Objects::nonNull).collect(java.util.stream.Collectors.toSet());
  var issue=movements.stream().filter(m->m.movementId().equals(issueMovementId)).filter(m->"ISSUE".equals(m.movementType())&&!reversed.contains(m.movementId())).filter(m->"PRODUCTION_JOB_CARD".equals(m.sourceSystem())).findFirst().orElseThrow(()->new NotFoundException("Active original Warehouse material issue was not found for this Job Card."));
  BigDecimal issued=issue.quantity();if(consumed.add(wastage).compareTo(issued)>0)throw new ConflictException("Consumed plus wastage quantity cannot exceed the original issue of "+issued.toPlainString()+".");
  List<ConsumptionView> prior=jdbc.query("SELECT id,job_card_id,issue_movement_id,item_id,issued_quantity,consumed_quantity,wastage_quantity,returned_quantity,warehouse_return_movement_id,unit_cost_base,currency_code,material_cost,reason,recorded_by,recorded_at FROM production_material_consumptions WHERE issue_movement_id = ?",(rs,row)->map(rs),issueMovementId);
  if(!prior.isEmpty()){ConsumptionView old=prior.get(0);if(old.consumedQuantity().compareTo(consumed)==0&&old.wastageQuantity().compareTo(wastage)==0&&old.reason().equals(note))return old;throw new ConflictException("This Warehouse issue already has an immutable consumption reconciliation.");}
  BigDecimal returned=issued.subtract(consumed).subtract(wastage);
  CostBasis cost=jdbc.query("SELECT (pol.unit_rate / conv.factor_to_base) AS unit_cost_base, pol.currency_code FROM warehouse_stock_movements wm JOIN warehouse_stock_reels reel ON reel.id=wm.reel_id JOIN warehouse_inwards inward ON inward.id=reel.inward_id JOIN goods_receipt_lines grl ON grl.id=inward.goods_receipt_line_id JOIN purchase_order_lines pol ON pol.id=grl.purchase_order_line_id JOIN item_unit_conversions conv ON conv.item_id=pol.item_id AND conv.unit_id=pol.unit_id WHERE wm.id=? AND pol.unit_rate IS NOT NULL",(rs,row)->new CostBasis(rs.getBigDecimal("unit_cost_base"),rs.getString("currency_code")),issueMovementId).stream().findFirst().orElse(null);
  BigDecimal unitCost=cost==null?null:cost.unitCostBase().setScale(6,java.math.RoundingMode.HALF_UP); String currency=cost==null?null:cost.currencyCode();
  BigDecimal materialCost=unitCost==null?null:unitCost.multiply(consumed.add(wastage)).setScale(6,java.math.RoundingMode.HALF_UP);
  UUID consumptionId=UUID.randomUUID();UUID returnId=null;
  if(returned.signum()>0)returnId=warehouse.returnUnusedMaterial(issueMovementId,consumptionId,returned,note,actorId).movementId();
  jdbc.update("INSERT INTO production_material_consumptions(id,job_card_id,issue_movement_id,item_id,issued_quantity,consumed_quantity,wastage_quantity,returned_quantity,warehouse_return_movement_id,unit_cost_base,currency_code,material_cost,reason,recorded_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",consumptionId,jobCardId,issueMovementId,issue.itemId(),issued,consumed,wastage,returned,returnId,unitCost,currency,materialCost,note,actorId);
  audit.record(actorId,"PRODUCTION_MATERIAL_CONSUMPTION_RECONCILED","PRODUCTION_JOB_CARD",jobCardId,note,Map.of("issueMovementId",issueMovementId.toString(),"issuedQuantity",issued.toPlainString()),Map.of("consumptionId",consumptionId.toString(),"consumedQuantity",consumed.toPlainString(),"wastageQuantity",wastage.toPlainString(),"returnedQuantity",returned.toPlainString(),"warehouseReturnMovementId",returnId==null?"":returnId.toString()));
  return new ConsumptionView(consumptionId,jobCardId,issueMovementId,issue.itemId(),issued,consumed,wastage,returned,returnId,unitCost,currency,materialCost,note,actorId,Instant.now());
 }
 @Transactional(readOnly=true) public List<ConsumptionView> list(UUID jobCardId){jobs.findById(jobCardId).orElseThrow(()->new NotFoundException("Production Job Card not found."));return jdbc.query("SELECT id,job_card_id,issue_movement_id,item_id,issued_quantity,consumed_quantity,wastage_quantity,returned_quantity,warehouse_return_movement_id,reason,recorded_by,recorded_at FROM production_material_consumptions WHERE job_card_id = ? ORDER BY recorded_at,id",(rs,row)->map(rs),jobCardId);}
 @Transactional(readOnly=true) public void assertAllIssuesReconciled(UUID jobCardId){
  ProductionJobCard job=jobs.findById(jobCardId).orElseThrow(()->new NotFoundException("Production Job Card not found."));
  if("COMPLETED".equals(job.getStatus()))return;
  var movements=warehouse.listMaterialIssues(jobCardId);var reversed=movements.stream().filter(m->"REVERSAL".equals(m.movementType())).map(ProductionWarehouseMaterialIssueLookup.MaterialIssueSnapshot::reversalOfMovementId).filter(java.util.Objects::nonNull).collect(java.util.stream.Collectors.toSet());
  long outstanding=movements.stream().filter(m->"ISSUE".equals(m.movementType())&&!reversed.contains(m.movementId())).filter(m->jdbc.queryForObject("SELECT COUNT(*) FROM production_material_consumptions WHERE issue_movement_id = ?",Long.class,m.movementId())==0L).count();
  if(outstanding>0)throw new ConflictException("Job Card completion is blocked until every active Warehouse material issue has an actual consumption, wastage and unused-return reconciliation. Outstanding issue count: "+outstanding+".");
 }
 private static ConsumptionView map(java.sql.ResultSet rs)throws java.sql.SQLException{return new ConsumptionView(rs.getObject("id",UUID.class),rs.getObject("job_card_id",UUID.class),rs.getObject("issue_movement_id",UUID.class),rs.getObject("item_id",UUID.class),rs.getBigDecimal("issued_quantity"),rs.getBigDecimal("consumed_quantity"),rs.getBigDecimal("wastage_quantity"),rs.getBigDecimal("returned_quantity"),rs.getObject("warehouse_return_movement_id",UUID.class),rs.getBigDecimal("unit_cost_base"),rs.getString("currency_code"),rs.getBigDecimal("material_cost"),rs.getString("reason"),rs.getObject("recorded_by",UUID.class),rs.getTimestamp("recorded_at").toInstant());}
 private record CostBasis(BigDecimal unitCostBase,String currencyCode){}
 public record ConsumptionView(UUID id,UUID jobCardId,UUID issueMovementId,UUID itemId,BigDecimal issuedQuantity,BigDecimal consumedQuantity,BigDecimal wastageQuantity,BigDecimal returnedQuantity,UUID warehouseReturnMovementId,BigDecimal unitCostBase,String currencyCode,BigDecimal materialCost,String reason,UUID recordedBy,Instant recordedAt){
  public ConsumptionView(UUID id,UUID jobCardId,UUID issueMovementId,UUID itemId,BigDecimal issuedQuantity,BigDecimal consumedQuantity,BigDecimal wastageQuantity,BigDecimal returnedQuantity,UUID warehouseReturnMovementId,String reason,UUID recordedBy,Instant recordedAt){this(id,jobCardId,issueMovementId,itemId,issuedQuantity,consumedQuantity,wastageQuantity,returnedQuantity,warehouseReturnMovementId,null,null,null,reason,recordedBy,recordedAt);}
 }
}
