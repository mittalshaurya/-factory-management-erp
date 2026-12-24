package com.factoryerp.warehouse.domain;

import com.factoryerp.masterdata.domain.Item;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "warehouse_stock_reels")
public class WarehouseStockReel {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "inward_id", nullable = false, updatable = false)
    private WarehouseInward inward;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false, updatable = false)
    private Item item;

    @Column(name = "reel_label", length = 120, updatable = false)
    private String reelLabel;

    @Column(name = "initial_quantity", nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal initialQuantity;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected WarehouseStockReel() {}

    public WarehouseStockReel(WarehouseInward inward, Item item, String reelLabel, BigDecimal initialQuantity) {
        this.inward = inward;
        this.item = item;
        this.reelLabel = reelLabel;
        this.initialQuantity = initialQuantity;
    }

    public UUID getId() { return id; }
    public WarehouseInward getInward() { return inward; }
    public Item getItem() { return item; }
    public String getReelLabel() { return reelLabel; }
    public BigDecimal getInitialQuantity() { return initialQuantity; }
}
