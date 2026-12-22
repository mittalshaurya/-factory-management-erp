package com.factoryerp.warehouse.domain;

import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "warehouse_stocktakes")
public class WarehouseStocktake {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;
    @Column(nullable = false, length = 80, unique = true, updatable = false)
    private String reference;
    @Column(nullable = false, length = 20)
    private String status = "DRAFT";
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "counted_by", nullable = false, updatable = false)
    private UserAccount countedBy;
    @CreationTimestamp
    @Column(name = "counted_at", nullable = false, updatable = false)
    private Instant countedAt;
    @Column(name = "submitted_at")
    private Instant submittedAt;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reviewed_by")
    private UserAccount reviewedBy;
    @Column(name = "reviewed_at")
    private Instant reviewedAt;
    @Column(name = "review_note", length = 500)
    private String reviewNote;

    protected WarehouseStocktake() {}

    public WarehouseStocktake(String reference, UserAccount countedBy) {
        this.reference = reference;
        this.countedBy = countedBy;
        this.status = "DRAFT";
    }

    public void submit() {
        if (!"DRAFT".equals(status)) throw new IllegalStateException("Only a draft stocktake can be submitted.");
        status = "SUBMITTED";
        submittedAt = Instant.now();
    }

    public void approve(UserAccount reviewer, String note) {
        if (!"SUBMITTED".equals(status)) throw new IllegalStateException("Only a submitted stocktake can be approved.");
        status = "APPROVED";
        reviewedBy = reviewer;
        reviewedAt = Instant.now();
        reviewNote = note;
    }

    public void reject(UserAccount reviewer, String note) {
        if (!"SUBMITTED".equals(status)) throw new IllegalStateException("Only a submitted stocktake can be rejected.");
        status = "REJECTED";
        reviewedBy = reviewer;
        reviewedAt = Instant.now();
        reviewNote = note;
    }

    public UUID getId() { return id; }
    public String getReference() { return reference; }
    public String getStatus() { return status; }
    public UserAccount getCountedBy() { return countedBy; }
    public Instant getCountedAt() { return countedAt; }
    public Instant getSubmittedAt() { return submittedAt; }
    public UserAccount getReviewedBy() { return reviewedBy; }
    public Instant getReviewedAt() { return reviewedAt; }
    public String getReviewNote() { return reviewNote; }
}
