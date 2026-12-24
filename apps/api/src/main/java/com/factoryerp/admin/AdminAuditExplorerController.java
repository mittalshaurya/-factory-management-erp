package com.factoryerp.admin;

import com.factoryerp.audit.AuditEvent;
import com.factoryerp.audit.AuditEventRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.JoinType;
import jakarta.persistence.criteria.Predicate;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/**
 * Admin audit explorer. It returns bounded, searchable event metadata only.
 * Full before/after snapshots remain behind the existing entity-specific
 * audit-history workflow.
 */
@RestController
@RequestMapping("/api/admin/audit")
@PreAuthorize("hasAuthority('audit:read')")
public class AdminAuditExplorerController {

    private static final int DEFAULT_PAGE_SIZE = 20;
    private static final int MAX_PAGE_SIZE = 100;
    private static final int MAX_FILTER_LENGTH = 80;

    private final AuditEventRepository auditEvents;

    public AdminAuditExplorerController(AuditEventRepository auditEvents) {
        this.auditEvents = auditEvents;
    }

    @GetMapping("/events")
    @Transactional(readOnly = true)
    public AuditSearchResult search(
            @RequestParam(required = false) String action,
            @RequestParam(required = false) String entityType,
            @RequestParam(required = false) UUID entityId,
            @RequestParam(required = false) String actor,
            @RequestParam(required = false) Instant from,
            @RequestParam(required = false) Instant to,
            @RequestParam(defaultValue = "0") Integer page,
            @RequestParam(defaultValue = "20") Integer size) {

        if (page == null || page < 0) {
            throw badRequest("Page must be zero or greater.");
        }
        if (from != null && to != null && !from.isBefore(to)) {
            throw badRequest("'from' must be earlier than 'to'; the 'to' value is exclusive.");
        }

        int effectiveSize = Math.min(MAX_PAGE_SIZE,
                Math.max(1, size == null ? DEFAULT_PAGE_SIZE : size));
        String actionFilter = normaliseFilter(action, "action");
        String entityTypeFilter = normaliseFilter(entityType, "entityType");
        String actorFilter = normaliseFilter(actor, "actor");

        Pageable pageable = PageRequest.of(page, effectiveSize,
                Sort.by(Sort.Order.desc("occurredAt"), Sort.Order.desc("id")));

        Specification<AuditEvent> filters = (root, query, criteriaBuilder) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (actionFilter != null) {
                predicates.add(criteriaBuilder.like(
                        criteriaBuilder.lower(root.get("action")),
                        "%" + actionFilter + "%"));
            }
            if (entityTypeFilter != null) {
                predicates.add(criteriaBuilder.like(
                        criteriaBuilder.lower(root.get("entityType")),
                        "%" + entityTypeFilter + "%"));
            }
            if (entityId != null) {
                predicates.add(criteriaBuilder.equal(root.get("entityId"), entityId));
            }
            if (actorFilter != null) {
                Join<AuditEvent, ?> actorJoin = root.join("actor", JoinType.LEFT);
                predicates.add(criteriaBuilder.like(
                        criteriaBuilder.lower(actorJoin.get("username")),
                        "%" + actorFilter + "%"));
            }
            if (from != null) {
                predicates.add(criteriaBuilder.greaterThanOrEqualTo(
                        root.get("occurredAt"), from));
            }
            if (to != null) {
                predicates.add(criteriaBuilder.lessThan(
                        root.get("occurredAt"), to));
            }

            return criteriaBuilder.and(predicates.toArray(Predicate[]::new));
        };

        Page<AuditEvent> result = auditEvents.findAll(filters, pageable);

        List<AuditItem> items = result.getContent().stream()
                .map(AdminAuditExplorerController::toAuditItem)
                .toList();
        return new AuditSearchResult(
                result.getNumber(),
                result.getSize(),
                result.getTotalElements(),
                result.getTotalPages(),
                result.hasNext(),
                items);
    }

    private static String normaliseFilter(String raw, String field) {
        if (raw == null || raw.isBlank()) {
            return null;
        }
        String value = raw.trim();
        if (value.length() > MAX_FILTER_LENGTH) {
            throw badRequest(field + " filter must not exceed " + MAX_FILTER_LENGTH + " characters.");
        }
        return value.toLowerCase(Locale.ROOT);
    }

    private static AuditItem toAuditItem(AuditEvent event) {
        return new AuditItem(
                event.getId(),
                event.getAction(),
                event.getEntityType(),
                event.getEntityId(),
                event.getActor() == null ? null : event.getActor().getUsername(),
                event.getReason(),
                event.getOccurredAt());
    }

    private static ResponseStatusException badRequest(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }

    public record AuditSearchResult(
            int page,
            int size,
            long totalElements,
            int totalPages,
            boolean hasNext,
            List<AuditItem> items) {}

    public record AuditItem(
            UUID id,
            String action,
            String entityType,
            UUID entityId,
            String actor,
            String reason,
            Instant occurredAt) {}
}
