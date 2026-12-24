package com.factoryerp.dispatch.persistence;

import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "dispatch_transporter_updates")
public class DispatchTransporterUpdate {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "dispatch_id", nullable = false)
    private DispatchShipment shipment;

    @Enumerated(EnumType.STRING)
    @Column(name = "update_type", nullable = false, length = 32)
    private UpdateType updateType;

    @Column(name = "reported_status", length = 80)
    private String reportedStatus;

    @Column(name = "reported_location", length = 160)
    private String reportedLocation;

    @Column(name = "reported_at")
    private Instant reportedAt;

    @Column(name = "transporter_reference", length = 120)
    private String transporterReference;

    @Column(name = "discrepancy_quantity", precision = 14, scale = 3)
    private BigDecimal discrepancyQuantity;

    @Column(name = "discrepancy_note", length = 1000)
    private String discrepancyNote;

    @Column(name = "evidence_reference", length = 240)
    private String evidenceReference;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "recorded_by", nullable = false)
    private UserAccount recordedBy;

    @CreationTimestamp
    @Column(name = "recorded_at", nullable = false, updatable = false)
    private Instant recordedAt;

    protected DispatchTransporterUpdate() {}

    public DispatchTransporterUpdate(
            DispatchShipment shipment,
            UpdateType updateType,
            String reportedStatus,
            String reportedLocation,
            Instant reportedAt,
            String transporterReference,
            BigDecimal discrepancyQuantity,
            String discrepancyNote,
            String evidenceReference,
            UserAccount recordedBy) {
        this.shipment = shipment;
        this.updateType = updateType;
        this.reportedStatus = reportedStatus;
        this.reportedLocation = reportedLocation;
        this.reportedAt = reportedAt;
        this.transporterReference = transporterReference;
        this.discrepancyQuantity = discrepancyQuantity;
        this.discrepancyNote = discrepancyNote;
        this.evidenceReference = evidenceReference;
        this.recordedBy = recordedBy;
    }

    public UUID getId() { return id; }
    public UpdateType getUpdateType() { return updateType; }
    public String getReportedStatus() { return reportedStatus; }
    public String getReportedLocation() { return reportedLocation; }
    public Instant getReportedAt() { return reportedAt; }
    public String getTransporterReference() { return transporterReference; }
    public BigDecimal getDiscrepancyQuantity() { return discrepancyQuantity; }
    public String getDiscrepancyNote() { return discrepancyNote; }
    public String getEvidenceReference() { return evidenceReference; }
    public Instant getRecordedAt() { return recordedAt; }

    public enum UpdateType {
        STATUS_UPDATE,
        DELIVERY_REPORTED,
        DISCREPANCY_REPORTED,
        DELIVERY_FAILED,
        RETURN_REPORTED
    }
}
