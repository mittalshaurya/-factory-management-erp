package com.factoryerp.warehouse.domain;

import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "warehouse_stock_movements")
public class WarehouseStockMovement {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false, updatable = false)
    private Item item;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reel_id", updatable = false)
    private WarehouseStockReel reel;

    @Column(name = "movement_type", nullable = false, length = 32, updatable = false)
    private String movementType;

    @Column(nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal quantity;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "source_location_id", updatable = false)
    private StorageLocation sourceLocation;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "destination_location_id", updatable = false)
    private StorageLocation destinationLocation;

    @Column(name = "source_system", length = 40, updatable = false)
    private String sourceSystem;

    @Column(name = "source_record_id", updatable = false)
    private UUID sourceRecordId;

    @Column(name = "idempotency_key", nullable = false, length = 160, unique = true, updatable = false)
    private String idempotencyKey;

    @Column(name = "transfer_group_id", updatable = false)
    private UUID transferGroupId;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reversal_of_id", updatable = false)
    private WarehouseStockMovement reversalOf;

    @Column(length = 500, updatable = false)
    private String reason;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "actor_account_id", nullable = false, updatable = false)
    private UserAccount actor;

    @CreationTimestamp
    @Column(name = "occurred_at", nullable = false, updatable = false)
    private Instant occurredAt;

    protected WarehouseStockMovement() {}

    public WarehouseStockMovement(Item item, WarehouseStockReel reel, String movementType,
                                  BigDecimal quantity, StorageLocation sourceLocation,
                                  StorageLocation destinationLocation, String sourceSystem,
                                  UUID sourceRecordId, String idempotencyKey, UUID transferGroupId,
                                  WarehouseStockMovement reversalOf, String reason, UserAccount actor) {
        this.item = item;
        this.reel = reel;
        this.movementType = movementType;
        this.quantity = quantity;
        this.sourceLocation = sourceLocation;
        this.destinationLocation = destinationLocation;
        this.sourceSystem = sourceSystem;
        this.sourceRecordId = sourceRecordId;
        this.idempotencyKey = idempotencyKey;
        this.transferGroupId = transferGroupId;
        this.reversalOf = reversalOf;
        this.reason = reason;
        this.actor = actor;
    }

    public UUID getId() { return id; }
    public Item getItem() { return item; }
    public WarehouseStockReel getReel() { return reel; }
    public String getMovementType() { return movementType; }
    public BigDecimal getQuantity() { return quantity; }
    public StorageLocation getSourceLocation() { return sourceLocation; }
    public StorageLocation getDestinationLocation() { return destinationLocation; }
    public String getSourceSystem() { return sourceSystem; }
    public UUID getSourceRecordId() { return sourceRecordId; }
    public String getIdempotencyKey() { return idempotencyKey; }
    public UUID getTransferGroupId() { return transferGroupId; }
    public WarehouseStockMovement getReversalOf() { return reversalOf; }
    public String getReason() { return reason; }
    public UserAccount getActor() { return actor; }
    public Instant getOccurredAt() { return occurredAt; }
}
