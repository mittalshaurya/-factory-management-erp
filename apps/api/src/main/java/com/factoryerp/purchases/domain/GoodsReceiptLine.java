package com.factoryerp.purchases.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.util.UUID;
@Entity @Table(name="goods_receipt_lines",uniqueConstraints=@UniqueConstraint(name="uq_goods_receipt_order_line",
 columnNames={"goods_receipt_id","purchase_order_line_id"}))
public class GoodsReceiptLine {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="goods_receipt_id",nullable=false) private GoodsReceipt goodsReceipt;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="purchase_order_line_id",nullable=false) private PurchaseOrderLine purchaseOrderLine;
 @Column(name="received_quantity",nullable=false,precision=20,scale=6) private BigDecimal receivedQuantity;
 protected GoodsReceiptLine(){}
 public GoodsReceiptLine(GoodsReceipt receipt,PurchaseOrderLine line,BigDecimal qty){this.goodsReceipt=receipt;this.purchaseOrderLine=line;this.receivedQuantity=qty;}
 public UUID getId(){return id;} public GoodsReceipt getGoodsReceipt(){return goodsReceipt;}
 public PurchaseOrderLine getPurchaseOrderLine(){return purchaseOrderLine;} public BigDecimal getReceivedQuantity(){return receivedQuantity;}
}
