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
 public ProductionJobCard(String number,UUID salesOrderId,String order,UUID specificationVersionId,String specVersion,String snapshot,java.math.BigDecimal quantity,String unit){
  if(number==null||number.isBlank()||salesOrderId==null||order==null||order.isBlank()||specificationVersionId==null||specVersion==null||specVersion.isBlank()||snapshot==null||snapshot.isBlank()||quantity==null||quantity.signum()<=0||unit==null||unit.isBlank()||unit.length()>20)
   throw new IllegalArgumentException("A valid Sales Order, its specification version, planned quantity and unit are required");
  jobCardNumber=number;this.salesOrderId=salesOrderId;salesOrderReference=order;
  salesBoxSpecificationVersionId=specificationVersionId;specificationVersion=specVersion;
  specificationSnapshot=snapshot;plannedQuantity=quantity;quantityUnit=unit;
 }
 public void confirmMaterialReady(){materialReady=true;}
 public void markInProgress(){if(!materialReady) throw new IllegalStateException("Job Card cannot be released before material readiness"); if(status.equals("COMPLETED")||status.equals("CANCELLED")) throw new IllegalStateException("Closed Job Card cannot start"); status="IN_PROGRESS";}
 public void complete(){if(!materialReady) throw new IllegalStateException("Material readiness is required"); status="COMPLETED";}
 public UUID getId(){return id;} public UUID getSalesOrderId(){return salesOrderId;} public UUID getSalesBoxSpecificationVersionId(){return salesBoxSpecificationVersionId;} public String getJobCardNumber(){return jobCardNumber;} public String getSalesOrderReference(){return salesOrderReference;} public String getSpecificationVersion(){return specificationVersion;} public String getSpecificationSnapshot(){return specificationSnapshot;} public java.math.BigDecimal getPlannedQuantity(){return plannedQuantity;} public String getQuantityUnit(){return quantityUnit;} public boolean isMaterialReady(){return materialReady;} public String getStatus(){return status;} public Instant getCreatedAt(){return createdAt;}
}
