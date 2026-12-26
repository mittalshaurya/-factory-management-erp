package com.factoryerp.purchases.domain;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.util.UUID;
@Entity @Table(name="purchase_order_lines")
public class PurchaseOrderLine {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="purchase_order_id",nullable=false) private PurchaseOrder purchaseOrder;
 @Column(name="line_number",nullable=false) private int lineNumber;
 @Enumerated(EnumType.STRING) @Column(name="line_category",nullable=false,length=40) private PurchaseLineCategory category;
 @ManyToOne(fetch=FetchType.LAZY) @JoinColumn(name="item_id") private Item item;
 @Column(nullable=false,length=300) private String description;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="unit_id",nullable=false) private UnitOfMeasure unit;
 @Column(name="ordered_quantity",nullable=false,precision=20,scale=6) private BigDecimal orderedQuantity;
 @Column(name="unit_rate",precision=20,scale=6) private BigDecimal unitRate;
 @Column(name="currency_code",nullable=false,length=3) private String currencyCode="INR";
 protected PurchaseOrderLine(){}
 public PurchaseOrderLine(PurchaseOrder po,int number,PurchaseLineCategory category,Item item,String desc,UnitOfMeasure unit,BigDecimal qty){this(po,number,category,item,desc,unit,qty,null,"INR");}
 public PurchaseOrderLine(PurchaseOrder po,int number,PurchaseLineCategory category,Item item,String desc,UnitOfMeasure unit,BigDecimal qty,BigDecimal rate,String currency){
  this.purchaseOrder=po;this.lineNumber=number;this.category=category;this.item=item;this.description=desc;this.unit=unit;this.orderedQuantity=qty;this.unitRate=rate;this.currencyCode=currency;
 }
 public UUID getId(){return id;} public PurchaseOrder getPurchaseOrder(){return purchaseOrder;} public int getLineNumber(){return lineNumber;}
 public PurchaseLineCategory getCategory(){return category;} public Item getItem(){return item;} public String getDescription(){return description;}
 public UnitOfMeasure getUnit(){return unit;} public BigDecimal getOrderedQuantity(){return orderedQuantity;} public BigDecimal getUnitRate(){return unitRate;} public String getCurrencyCode(){return currencyCode;}
}
