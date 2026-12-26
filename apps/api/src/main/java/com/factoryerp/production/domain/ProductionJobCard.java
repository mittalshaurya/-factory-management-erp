package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="production_job_cards")
public class ProductionJobCard {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="job_card_number",nullable=false,unique=true,length=40) private String jobCardNumber;
 @Column(name="sales_order_id") private UUID salesOrderId;
 @Column(name="sales_box_specification_version_id") private UUID salesBoxSpecificationVersionId;
 @Column(name="sales_order_revision_at_creation",nullable=false) private int salesOrderRevisionAtCreation;
 @Column(name="sales_order_reviewed_revision",nullable=false) private int salesOrderReviewedRevision;
 @Column(name="sales_order_revision_pending") private Integer salesOrderRevisionPending;
 @Column(name="sales_order_review_required",nullable=false) private boolean salesOrderReviewRequired;
 @Column(name="sales_order_reviewed_at") private Instant salesOrderReviewedAt;
 @Column(name="sales_order_reviewed_by") private UUID salesOrderReviewedBy;
 @Column(name="sales_order_review_note",length=500) private String salesOrderReviewNote;\n @Column(name="cancellation_hold_id") private UUID cancellationHoldId;
 @Column(name="buffer_stock",nullable=false) private boolean bufferStock;
 @Column(name="sales_order_reference",nullable=false,length=80) private String salesOrderReference;
 @Column(name="specification_version",nullable=false,length=80) private String specificationVersion;
 @Column(name="specification_snapshot",nullable=false,columnDefinition="text") private String specificationSnapshot;
 @Column(name="planned_quantity",nullable=false,precision=14,scale=3) private java.math.BigDecimal plannedQuantity;
 @Column(name="quantity_unit",nullable=false,length=20) private String quantityUnit;
 @Column(name="material_ready",nullable=false) private boolean materialReady;
 @Column(nullable=false,length=24) private String status="PLANNED";
 @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt=Instant.now();
 @Version private long version;
 protected ProductionJobCard(){}
 public ProductionJobCard(String number,String order,String specVersion,String snapshot,java.math.BigDecimal quantity,String unit){
  if(number==null||number.isBlank()||order==null||order.isBlank()||specVersion==null||specVersion.isBlank()||snapshot==null||snapshot.isBlank()||quantity==null||quantity.signum()<=0||unit==null||unit.isBlank()) throw new IllegalArgumentException("Valid job, order, specification and planned quantity are required");
  jobCardNumber=number; salesOrderReference=order; specificationVersion=specVersion; specificationSnapshot=snapshot; plannedQuantity=quantity; quantityUnit=unit;
 }
 public ProductionJobCard(String number,UUID salesOrderId,String order,UUID specificationVersionId,int orderRevision,String specVersion,String snapshot,java.math.BigDecimal quantity,String unit){
  if(number==null||number.isBlank()||salesOrderId==null||order==null||order.isBlank()||specificationVersionId==null||specVersion==null||specVersion.isBlank()||snapshot==null||snapshot.isBlank()||quantity==null||quantity.signum()<=0||unit==null||unit.isBlank()||unit.length()>20||orderRevision<1)
   throw new IllegalArgumentException("A valid Sales Order, its specification version, planned quantity and unit are required");
  jobCardNumber=number;this.salesOrderId=salesOrderId;salesOrderReference=order;
  salesBoxSpecificationVersionId=specificationVersionId;salesOrderRevisionAtCreation=orderRevision;
  salesOrderReviewedRevision=orderRevision;specificationVersion=specVersion;
  specificationSnapshot=snapshot;plannedQuantity=quantity;quantityUnit=unit;
 }
 public void flagSalesOrderReview(int revision){
  if(salesOrderId==null||revision<1)throw new IllegalArgumentException("A linked Sales Order revision is required");
  salesOrderReviewRequired=true;salesOrderRevisionPending=revision;
  salesOrderReviewedAt=null;salesOrderReviewedBy=null;salesOrderReviewNote=null;
 }
 public void acknowledgeSalesOrderReview(UUID actor,String note){
  if(!salesOrderReviewRequired||salesOrderRevisionPending==null)throw new IllegalStateException("No Sales Order amendment is awaiting review");
  if(note==null||note.isBlank()||note.trim().length()>500)throw new IllegalArgumentException("A review note of 1 to 500 characters is required");
  salesOrderReviewedRevision=salesOrderRevisionPending;salesOrderRevisionPending=null;
  salesOrderReviewRequired=false;salesOrderReviewedAt=Instant.now();salesOrderReviewedBy=actor;salesOrderReviewNote=note.trim();
 }
 public void confirmMaterialReady(){materialReady=true;}
 public void markInProgress(){if(!materialReady) throw new IllegalStateException("Job Card cannot be released before material readiness"); if(status.equals("COMPLETED")||status.equals("CANCELLED")) throw new IllegalStateException("Closed Job Card cannot start"); status="IN_PROGRESS";}
 public void complete(){if(!materialReady) throw new IllegalStateException("Material readiness is required"); if(!"IN_PROGRESS".equals(status)) throw new IllegalStateException("Only an IN_PROGRESS Job Card can be completed"); status="COMPLETED";}
 public UUID getId(){return id;} public UUID getSalesOrderId(){return salesOrderId;} public UUID getSalesBoxSpecificationVersionId(){return salesBoxSpecificationVersionId;} public int getSalesOrderRevisionAtCreation(){return salesOrderRevisionAtCreation;} public int getSalesOrderReviewedRevision(){return salesOrderReviewedRevision;} public Integer getSalesOrderRevisionPending(){return salesOrderRevisionPending;} public boolean isSalesOrderReviewRequired(){return salesOrderReviewRequired;} public Instant getSalesOrderReviewedAt(){return salesOrderReviewedAt;} public UUID getSalesOrderReviewedBy(){return salesOrderReviewedBy;} public String getSalesOrderReviewNote(){return salesOrderReviewNote;} public UUID getCancellationHoldId(){return cancellationHoldId;} public boolean isBufferStock(){return bufferStock;} public String getJobCardNumber(){return jobCardNumber;} public String getSalesOrderReference(){return salesOrderReference;} public String getSpecificationVersion(){return specificationVersion;} public String getSpecificationSnapshot(){return specificationSnapshot;} public java.math.BigDecimal getPlannedQuantity(){return plannedQuantity;} public String getQuantityUnit(){return quantityUnit;} public boolean isMaterialReady(){return materialReady;} public String getStatus(){return status;} public Instant getCreatedAt(){return createdAt;}
}
