package com.factoryerp.masterdata.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "master_machines")
public class Machine {
    @Id
    private UUID id;

    @Column(name = "machine_code", nullable = false, length = 64, updatable = false)
    private String machineCode;

    @Column(nullable = false, length = 180)
    private String name;

    @Column(name = "machine_type", nullable = false, length = 60)
    private String machineType;

    @Column(length = 120)
    private String manufacturer;

    @Column(name = "model_number", length = 120)
    private String modelNumber;

    @Column(name = "serial_number", length = 120)
    private String serialNumber;

    @Column(name = "specification_notes", columnDefinition = "text")
    private String specificationNotes;

    @Column(name = "installation_date")
    private LocalDate installationDate;

    @Column(name = "location_description", length = 200)
    private String locationDescription;

    @Column(nullable = false)
    private boolean active = true;

    @Column(name = "qr_payload", nullable = false, length = 36, updatable = false)
    private String qrPayload;

    @Column(name = "created_by_account_id", nullable = false, updatable = false)
    private UUID createdByAccountId;

    @Column(name = "updated_by_account_id", nullable = false)
    private UUID updatedByAccountId;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Version
    private long version;

    protected Machine() {}

    public Machine(String machineCode, String name, String machineType, String manufacturer,
                   String modelNumber, String serialNumber, String specificationNotes,
                   LocalDate installationDate, String locationDescription, UUID actorId) {
        this.id = UUID.randomUUID();
        this.machineCode = machineCode;
        this.qrPayload = UUID.randomUUID().toString();
        this.createdByAccountId = actorId;
        this.updatedByAccountId = actorId;
        update(name, machineType, manufacturer, modelNumber, serialNumber,
                specificationNotes, installationDate, locationDescription, true, actorId);
    }

    public void update(String name, String machineType, String manufacturer, String modelNumber,
                       String serialNumber, String specificationNotes, LocalDate installationDate,
                       String locationDescription, boolean active, UUID actorId) {
        this.name = name;
        this.machineType = machineType;
        this.manufacturer = manufacturer;
        this.modelNumber = modelNumber;
        this.serialNumber = serialNumber;
        this.specificationNotes = specificationNotes;
        this.installationDate = installationDate;
        this.locationDescription = locationDescription;
        this.active = active;
        this.updatedByAccountId = actorId;
    }

    public UUID getId() { return id; }
    public String getMachineCode() { return machineCode; }
    public String getName() { return name; }
    public String getMachineType() { return machineType; }
    public String getManufacturer() { return manufacturer; }
    public String getModelNumber() { return modelNumber; }
    public String getSerialNumber() { return serialNumber; }
    public String getSpecificationNotes() { return specificationNotes; }
    public LocalDate getInstallationDate() { return installationDate; }
    public String getLocationDescription() { return locationDescription; }
    public boolean isActive() { return active; }
    public String getQrPayload() { return qrPayload; }
    public UUID getCreatedByAccountId() { return createdByAccountId; }
    public UUID getUpdatedByAccountId() { return updatedByAccountId; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
