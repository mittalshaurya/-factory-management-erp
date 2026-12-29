package com.factoryerp.masterdata.domain;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "items")
public class Item {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "item_code", nullable = false, length = 64)
    private String code;

    @Column(nullable = false, length = 180)
    private String name;

    @Column(length = 100)
    private String category;

    @Enumerated(EnumType.STRING)
    @Column(name = "item_type", length = 24)
    private ItemType itemType;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "base_unit_id", nullable = false)
    private UnitOfMeasure baseUnit;

    @Column(name = "specification_notes", columnDefinition = "text")
    private String specificationNotes;

    @Column(nullable = false)
    private boolean active = true;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Version
    private long version;

    protected Item() {}

    public Item(String code, String name, String category, ItemType itemType, UnitOfMeasure baseUnit,
                String specificationNotes, boolean active) {
        update(code, name, category, itemType, baseUnit, specificationNotes, active);
    }

    public void update(String code, String name, String category, ItemType itemType, UnitOfMeasure baseUnit,
                       String specificationNotes, boolean active) {
        this.code = code;
        this.name = name;
        this.category = category;
        this.itemType = itemType;
        this.baseUnit = baseUnit;
        this.specificationNotes = specificationNotes;
        this.active = active;
    }

    public UUID getId() { return id; }
    public String getCode() { return code; }
    public String getName() { return name; }
    public String getCategory() { return category; }
    public ItemType getItemType() { return itemType; }
    public UnitOfMeasure getBaseUnit() { return baseUnit; }
    public String getSpecificationNotes() { return specificationNotes; }
    public boolean isActive() { return active; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
