package com.factoryerp.maintenance.persistence;

import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "maintenance_breakdown_events")
public class MaintenanceBreakdownEvent {
    @Id
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "breakdown_id", nullable = false)
    private MaintenanceBreakdownRecord breakdown;

    @Column(name = "event_type", nullable = false, length = 32)
    private String eventType;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "actor_account_id", nullable = false)
    private UserAccount actor;

    @Column(length = 2000)
    private String note;

    @Column(name = "occurred_at", nullable = false, updatable = false)
    private Instant occurredAt;

    protected MaintenanceBreakdownEvent() {}

    public MaintenanceBreakdownEvent(MaintenanceBreakdownRecord breakdown, String eventType,
                                     UserAccount actor, String note, Instant occurredAt) {
        this.id = UUID.randomUUID();
        this.breakdown = breakdown;
        this.eventType = eventType;
        this.actor = actor;
        this.note = note == null ? null : note.strip();
        this.occurredAt = occurredAt;
    }

    public UUID getId() { return id; }
    public String getEventType() { return eventType; }
    public UserAccount getActor() { return actor; }
    public String getNote() { return note; }
    public Instant getOccurredAt() { return occurredAt; }
}
