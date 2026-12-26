package com.factoryerp.admin;

import com.factoryerp.audit.AuditEvent;
import com.factoryerp.audit.AuditEventRepository;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Safe, bounded activity feed for the Admin dashboard.
 *
 * <p>The feed deliberately exposes event metadata only. Detailed before/after
 * snapshots remain behind the entity-specific, permission-checked audit
 * history endpoint.</p>
 */
@RestController
@RequestMapping("/api/admin/dashboard")
public class AdminDashboardActivityController {

    private static final int DEFAULT_LIMIT = 20;
    private static final int MAX_LIMIT = 50;

    private final AuditEventRepository auditEvents;

    public AdminDashboardActivityController(AuditEventRepository auditEvents) {
        this.auditEvents = auditEvents;
    }

    @GetMapping("/activity")
    @PreAuthorize("hasAuthority('admin:dashboard:activity:read')")
    @Transactional(readOnly = true)
    public ActivityFeed activity(@RequestParam(defaultValue = "20") Integer limit) {
        int effectiveLimit = Math.min(MAX_LIMIT, Math.max(1, limit == null ? DEFAULT_LIMIT : limit));
        List<ActivityItem> items = auditEvents.findTop50ByOrderByOccurredAtDescIdDesc()
                .stream()
                .limit(effectiveLimit)
                .map(AdminDashboardActivityController::toActivityItem)
                .toList();
        return new ActivityFeed(effectiveLimit, items);
    }

    private static ActivityItem toActivityItem(AuditEvent event) {
        return new ActivityItem(
                event.getId(),
                event.getAction(),
                event.getEntityType(),
                event.getEntityId(),
                event.getActor() == null ? null : event.getActor().getUsername(),
                event.getReason(),
                event.getOccurredAt());
    }

    public record ActivityFeed(int limit, List<ActivityItem> items) {}

    public record ActivityItem(
            UUID id,
            String action,
            String entityType,
            UUID entityId,
            String actor,
            String reason,
            Instant occurredAt) {}
}
