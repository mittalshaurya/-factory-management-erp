package com.factoryerp.sales.domain;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "sales_customers")
public class SalesCustomer {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false, length = 150)
    private String name;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private CustomerCategory category;

    @Column(nullable = false)
    private boolean active = true;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Version
    @Column(nullable = false)
    private long version;

    protected SalesCustomer() {}

    public SalesCustomer(String name, CustomerCategory category) {
        this.name = cleanName(name);
        this.category = category;
        this.active = true;
    }

    public void update(String newName, CustomerCategory newCategory) {
        this.name = cleanName(newName);
        this.category = newCategory;
    }

    public void setActive(boolean active) {
        this.active = active;
    }

    private static String cleanName(String value) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException("Customer name is required.");
        }
        String clean = value.trim();
        if (clean.length() > 150) {
            throw new IllegalArgumentException("Customer name must be 150 characters or fewer.");
        }
        return clean;
    }

    public UUID getId() { return id; }
    public String getName() { return name; }
    public CustomerCategory getCategory() { return category; }
    public boolean isActive() { return active; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
    public long getVersion() { return version; }
}
