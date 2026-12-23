package com.factoryerp.audit;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.domain.Specification;

import java.util.List;
import java.util.UUID;

public interface AuditEventRepository extends JpaRepository<AuditEvent, UUID>,
        JpaSpecificationExecutor<AuditEvent> {

    List<AuditEvent> findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc(String entityType, UUID entityId);

    List<AuditEvent> findTop50ByOrderByOccurredAtDescIdDesc();

    /**
     * Page audit events with the actor loaded in the same query. Dynamic
     * specifications omit absent filters entirely, avoiding untyped NULL
     * parameters in PostgreSQL predicates such as "? is null".
     */
    @Override
    @EntityGraph(attributePaths = "actor")
    Page<AuditEvent> findAll(Specification<AuditEvent> specification, Pageable pageable);
}
