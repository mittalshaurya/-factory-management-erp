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
@Table(name = "warehouse_stock_reservations")
public class WarehouseStockReservation {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "item_id", nullable = false, updatable = false)
    private Item item;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "location_id", nullable = false, updatable = false)
    private StorageLocation location;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reel_id", updatable = false)
    private WarehouseStockReel reel;
    @Column(nullable = false, precision = 20, scale = 6, updatable = false)
    private BigDecimal quantity;
    @Column(name = "source_system", nullable = false, length = 40, updatable = false)
    private String sourceSystem;
    @Column(name = "source_record_id", nullable = false, updatable = false)
    private UUID sourceRecordId;
    @Column(name = "idempotency_key", nullable = false, length = 160, unique = true, updatable = false)
    private String idempotencyKey;
    @Column(nullable = false, length = 16)
    private String status = "ACTIVE";
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "actor_account_id", nullable = false, updatable = false)
    private UserAccount actor;
    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;
    @Column(name = "resolved_at")
    private Instant resolvedAt;
    protected WarehouseStockReservation() {}
    public UUID getId() { return id; }
}
