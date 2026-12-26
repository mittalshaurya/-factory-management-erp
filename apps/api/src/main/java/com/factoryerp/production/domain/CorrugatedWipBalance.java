package com.factoryerp.production.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.util.UUID;
@Entity @Table(name="production_corrugated_wip")
public class CorrugatedWipBalance {
 @Id @Column(name="job_card_id") private UUID jobCardId;
 @Column(name="available_quantity",nullable=false,precision=14,scale=3) private BigDecimal availableQuantity=BigDecimal.ZERO;
 @Column(name="quantity_unit",nullable=false,length=20) private String quantityUnit;\n @Column(name="cancellation_hold_id") private UUID cancellationHoldId;
 @Column(name="buffer_stock",nullable=false) private boolean bufferStock;
 @Version private long version;
 protected CorrugatedWipBalance(){}
 public CorrugatedWipBalance(UUID jobCardId,String unit){this.jobCardId=jobCardId;this.quantityUnit=unit;}
 public void receive(BigDecimal quantity){if(cancellationHoldId!=null)throw new IllegalStateException("WIP is on Sales Order cancellation hold");if(quantity==null||quantity.signum()<=0)throw new IllegalArgumentException("Received WIP quantity must be positive");availableQuantity=availableQuantity.add(quantity);}
 public void issue(BigDecimal quantity){if(cancellationHoldId!=null)throw new IllegalStateException("WIP is on Sales Order cancellation hold");availableQuantity=ProductionRules.remainingWip(availableQuantity,quantity);}
 public UUID getJobCardId(){return jobCardId;} public BigDecimal getAvailableQuantity(){return availableQuantity;} public String getQuantityUnit(){return quantityUnit;} public UUID getCancellationHoldId(){return cancellationHoldId;} public boolean isBufferStock(){return bufferStock;} public boolean isCancellationHeld(){return cancellationHoldId!=null;}
}
