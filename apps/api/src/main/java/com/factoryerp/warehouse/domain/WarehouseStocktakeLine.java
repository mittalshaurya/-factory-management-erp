package com.factoryerp.warehouse.domain;

import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.StorageLocation;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.util.UUID;

@Entity
@Table(name = "warehouse_stocktake_lines")
public class WarehouseStocktakeLine {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "stocktake_id", nullable = false, updatable = false)
    private WarehouseStocktake stocktake;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false, updatable = false)
    private Item item;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "location_id", nullable = false, updatable = false)
    private StorageLocation location;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reel_id", updatable = false)
    private WarehouseStockReel reel;
    @Column(name = "book_quantity", nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal bookQuantity;
    @Column(name = "physical_quantity", nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal physicalQuantity;
    @Column(name = "variance", insertable = false, updatable = false, precision = 20, scale = 6)
    private BigDecimal variance;

    protected WarehouseStocktakeLine() {}

    public WarehouseStocktakeLine(WarehouseStocktake stocktake, Item item, StorageLocation location,
                                  WarehouseStockReel reel, BigDecimal bookQuantity, BigDecimal physicalQuantity) {
        this.stocktake = stocktake;
        this.item = item;
        this.location = location;
        this.reel = reel;
        this.bookQuantity = bookQuantity;
        this.physicalQuantity = physicalQuantity;
    }

    public UUID getId() { return id; }
    public WarehouseStocktake getStocktake() { return stocktake; }
    public Item getItem() { return item; }
    public StorageLocation getLocation() { return location; }
    public WarehouseStockReel getReel() { return reel; }
    public BigDecimal getBookQuantity() { return bookQuantity; }
    public BigDecimal getPhysicalQuantity() { return physicalQuantity; }
    public BigDecimal getVariance() { return variance; }
}
