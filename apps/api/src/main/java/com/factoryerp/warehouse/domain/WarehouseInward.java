package com.factoryerp.warehouse.domain;

import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "warehouse_inwards")
public class WarehouseInward {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "goods_receipt_id", nullable = false, updatable = false)
    private UUID goodsReceiptId;

    @Column(name = "goods_receipt_line_id", nullable = false, updatable = false, unique = true)
    private UUID goodsReceiptLineId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false, updatable = false)
    private Item item;

    @Column(name = "source_quantity", nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal sourceQuantity;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "source_unit_id", nullable = false, updatable = false)
    private UnitOfMeasure sourceUnit;

    @Column(name = "checked_quantity", nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal checkedQuantity;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "checked_unit_id", nullable = false, updatable = false)
    private UnitOfMeasure checkedUnit;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "location_id", nullable = false, updatable = false)
    private StorageLocation location;

    @Column(name = "discrepancy_note", columnDefinition = "text", updatable = false)
    private String discrepancyNote;

    @Column(name = "quality_decision_ref", updatable = false)
    private UUID qualityDecisionRef;

    @Column(nullable = false, length = 32)
    private String status = "AWAITING_QUALITY";

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "recorded_by", nullable = false, updatable = false)
    private UserAccount recordedBy;

    @CreationTimestamp
    @Column(name = "recorded_at", nullable = false, updatable = false)
    private Instant recordedAt;

    protected WarehouseInward() {}

    public WarehouseInward(UUID goodsReceiptId, UUID goodsReceiptLineId, Item item,
                           BigDecimal sourceQuantity, UnitOfMeasure sourceUnit,
                           BigDecimal checkedQuantity, UnitOfMeasure checkedUnit,
                           StorageLocation location, String discrepancyNote, UserAccount recordedBy) {
        this.goodsReceiptId = goodsReceiptId;
        this.goodsReceiptLineId = goodsReceiptLineId;
        this.item = item;
        this.sourceQuantity = sourceQuantity;
        this.sourceUnit = sourceUnit;
        this.checkedQuantity = checkedQuantity;
        this.checkedUnit = checkedUnit;
        this.location = location;
        this.discrepancyNote = discrepancyNote;
        this.recordedBy = recordedBy;
        this.status = "AWAITING_QUALITY";
    }

    public UUID getId() { return id; }
    public UUID getGoodsReceiptId() { return goodsReceiptId; }
    public UUID getGoodsReceiptLineId() { return goodsReceiptLineId; }
    public Item getItem() { return item; }
    public BigDecimal getSourceQuantity() { return sourceQuantity; }
    public UnitOfMeasure getSourceUnit() { return sourceUnit; }
    public BigDecimal getCheckedQuantity() { return checkedQuantity; }
    public UnitOfMeasure getCheckedUnit() { return checkedUnit; }
    public StorageLocation getLocation() { return location; }
    public String getDiscrepancyNote() { return discrepancyNote; }
    public UUID getQualityDecisionRef() { return qualityDecisionRef; }
    public String getStatus() { return status; }
    public UserAccount getRecordedBy() { return recordedBy; }
    public Instant getRecordedAt() { return recordedAt; }
}
