package com.factoryerp.purchases.domain;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
@Entity @Table(name="purchase_orders")
public class PurchaseOrder {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="order_number",nullable=false,length=32) private String orderNumber;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="supplier_id",nullable=false) private Supplier supplier;
 @Column(name="order_date",nullable=false) private LocalDate orderDate;
 @Column(name="expected_delivery_date") private LocalDate expectedDeliveryDate;
 @Column(columnDefinition="text") private String notes;
 @OneToMany(mappedBy="purchaseOrder",cascade=CascadeType.ALL,orphanRemoval=true) @OrderBy("lineNumber ASC")
 private List<PurchaseOrderLine> lines=new ArrayList<>();
 @CreationTimestamp @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt;
 @UpdateTimestamp @Column(name="updated_at",nullable=false) private Instant updatedAt;
 @Version private long version;
 protected PurchaseOrder(){}
 public PurchaseOrder(String number,Supplier supplier,LocalDate date,LocalDate expected,String notes){
  this.orderNumber=number;this.supplier=supplier;this.orderDate=date;this.expectedDeliveryDate=expected;this.notes=notes;
 }
 public void addLine(int number,PurchaseLineCategory category,Item item,String description,UnitOfMeasure unit,BigDecimal quantity){addLine(number,category,item,description,unit,quantity,null,"INR");}
 public void addLine(int number,PurchaseLineCategory category,Item item,String description,UnitOfMeasure unit,BigDecimal quantity,BigDecimal unitRate,String currencyCode){
  lines.add(new PurchaseOrderLine(this,number,category,item,description,unit,quantity,unitRate,currencyCode));
 }
 public UUID getId(){return id;} public String getOrderNumber(){return orderNumber;} public Supplier getSupplier(){return supplier;}
 public LocalDate getOrderDate(){return orderDate;} public LocalDate getExpectedDeliveryDate(){return expectedDeliveryDate;}
 public String getNotes(){return notes;} public List<PurchaseOrderLine> getLines(){return List.copyOf(lines);}
 public Instant getCreatedAt(){return createdAt;} public Instant getUpdatedAt(){return updatedAt;} public long getVersion(){return version;}
}
