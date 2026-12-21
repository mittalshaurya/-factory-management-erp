package com.factoryerp.masterdata.domain;

import jakarta.persistence.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "item_unit_conversions",
       uniqueConstraints = @UniqueConstraint(name = "uq_item_unit_conversion", columnNames = {"item_id", "unit_id"}))
public class ItemUnitConversion {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false)
    private Item item;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "unit_id", nullable = false)
    private UnitOfMeasure unit;

    @Column(name = "factor_to_base", nullable = false, precision = 20, scale = 6)
    private BigDecimal factorToBase;

    @Column(name = "is_base_unit", nullable = false)
    private boolean baseUnit;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    protected ItemUnitConversion() {}

    public ItemUnitConversion(Item item, UnitOfMeasure unit, BigDecimal factorToBase, boolean baseUnit) {
        this.item = item;
        this.unit = unit;
        this.factorToBase = factorToBase;
        this.baseUnit = baseUnit;
    }

    public void changeBaseUnit(UnitOfMeasure unit) {
        if (!baseUnit) {
            throw new IllegalStateException("Only the base-unit conversion can change its unit.");
        }
        this.unit = unit;
        this.factorToBase = BigDecimal.ONE.setScale(6);
    }

    public UUID getId() { return id; }
    public Item getItem() { return item; }
    public UnitOfMeasure getUnit() { return unit; }
    public BigDecimal getFactorToBase() { return factorToBase; }
    public boolean isBaseUnit() { return baseUnit; }
    public Instant getCreatedAt() { return createdAt; }
}
