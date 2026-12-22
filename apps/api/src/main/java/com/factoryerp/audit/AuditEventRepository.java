package com.factoryerp.audit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
public interface AuditEventRepository extends JpaRepository<AuditEvent,UUID> {
 List<AuditEvent> findTop200ByEntityTypeAndEntityIdOrderByOccurredAtDesc(String entityType,UUID entityId);
 List<AuditEvent> findTop50ByOrderByOccurredAtDescIdDesc();

 @EntityGraph(attributePaths = "actor")
 @Query(value = """
  select event from AuditEvent event
  left join event.actor actor
  where (:action is null or lower(event.action) like lower(concat('%', :action, '%')))
    and (:entityType is null or lower(event.entityType) like lower(concat('%', :entityType, '%')))
    and (:entityId is null or event.entityId = :entityId)
    and (:actor is null or lower(actor.username) like lower(concat('%', :actor, '%')))
    and (:fromInclusive is null or event.occurredAt >= :fromInclusive)
    and (:toExclusive is null or event.occurredAt < :toExclusive)
  """,
  countQuery = """
  select count(event) from AuditEvent event
  left join event.actor actor
  where (:action is null or lower(event.action) like lower(concat('%', :action, '%')))
    and (:entityType is null or lower(event.entityType) like lower(concat('%', :entityType, '%')))
    and (:entityId is null or event.entityId = :entityId)
    and (:actor is null or lower(actor.username) like lower(concat('%', :actor, '%')))
    and (:fromInclusive is null or event.occurredAt >= :fromInclusive)
    and (:toExclusive is null or event.occurredAt < :toExclusive)
  """)
 Page<AuditEvent> searchForAdmin(
  @Param("action") String action,
  @Param("entityType") String entityType,
  @Param("entityId") UUID entityId,
  @Param("actor") String actor,
  @Param("fromInclusive") Instant fromInclusive,
  @Param("toExclusive") Instant toExclusive,
  Pageable pageable
 );
}
