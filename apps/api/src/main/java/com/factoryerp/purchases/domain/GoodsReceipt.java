package com.factoryerp.purchases.domain;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
@Entity @Table(name="goods_receipts")
public class GoodsReceipt {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="receipt_number",nullable=false,length=32) private String receiptNumber;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="purchase_order_id",nullable=false) private PurchaseOrder purchaseOrder;
 @Column(name="receipt_date",nullable=false) private LocalDate receiptDate;
 @Column(name="supplier_document_number",length=80) private String supplierDocumentNumber;
 @Enumerated(EnumType.STRING) @Column(nullable=false,length=20) private GoodsReceiptStage stage=GoodsReceiptStage.RECEIVED;
 @Column(columnDefinition="text") private String notes;
 @OneToMany(mappedBy="goodsReceipt",cascade=CascadeType.ALL,orphanRemoval=true) @OrderBy("id ASC")
 private List<GoodsReceiptLine> lines=new ArrayList<>();
 @CreationTimestamp @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt;
 protected GoodsReceipt(){}
 public GoodsReceipt(String number,PurchaseOrder po,LocalDate date,String document,String notes){
  this.receiptNumber=number;this.purchaseOrder=po;this.receiptDate=date;this.supplierDocumentNumber=document;this.notes=notes;
 }
 public void addLine(PurchaseOrderLine line,java.math.BigDecimal quantity){lines.add(new GoodsReceiptLine(this,line,quantity));}
 public UUID getId(){return id;} public String getReceiptNumber(){return receiptNumber;} public PurchaseOrder getPurchaseOrder(){return purchaseOrder;}
 public LocalDate getReceiptDate(){return receiptDate;} public String getSupplierDocumentNumber(){return supplierDocumentNumber;}
 public GoodsReceiptStage getStage(){return stage;} public String getNotes(){return notes;} public List<GoodsReceiptLine> getLines(){return List.copyOf(lines);}
 public Instant getCreatedAt(){return createdAt;}
}
