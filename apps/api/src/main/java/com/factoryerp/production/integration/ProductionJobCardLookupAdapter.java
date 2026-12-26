package com.factoryerp.production.integration;

import com.factoryerp.integration.production.ProductionJobCardLookup;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.stereotype.Service;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Production-owned adapter; Warehouse never reads Production tables directly. */
@Service
public class ProductionJobCardLookupAdapter implements ProductionJobCardLookup {
    private final ProductionJobCardRepository jobs;
    private final JdbcTemplate jdbc;

    public ProductionJobCardLookupAdapter(ProductionJobCardRepository jobs, JdbcTemplate jdbc) {
        this.jobs = jobs;
        this.jdbc = jdbc;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<JobCardReference> findJobCard(UUID jobCardId) {
        return jobs.findById(jobCardId).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId(), job.isMaterialReady(), job.isSalesOrderReviewRequired()));
    }

    @Override
    @Transactional
    public Optional<JobCardReference> findJobCardForUpdate(UUID jobCardId) {
        return jobs.findByIdForUpdate(jobCardId).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId(), job.isMaterialReady(), job.isSalesOrderReviewRequired()));
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<JobCardReference> findJobCardByNumber(String jobCardNumber) {
        if (jobCardNumber == null || jobCardNumber.isBlank()) return Optional.empty();
        return jobs.findByJobCardNumber(jobCardNumber.trim()).map(job ->
                new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId(), job.isMaterialReady(), job.isSalesOrderReviewRequired()));
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<MaterialRequirement> findMaterialRequirement(UUID jobCardId, UUID rawMaterialItemId) {
        return jdbc.query("""
                SELECT (line ->> 'rawMaterialItemId')::uuid AS item_id,
                       ((line ->> 'quantityPerFinishedBox')::numeric * jc.planned_quantity) AS planned_quantity,
                       line ->> 'unitCode' AS unit_code
                FROM production_job_cards jc
                CROSS JOIN LATERAL jsonb_array_elements(
                    COALESCE(jc.specification_snapshot::jsonb #> '{attributes,billOfMaterials}', '[]'::jsonb)
                ) AS line
                WHERE jc.id = ? AND line ->> 'rawMaterialItemId' = ?
                """, (rs, row) -> new MaterialRequirement(
                rs.getObject("item_id", UUID.class), rs.getBigDecimal("planned_quantity"),
                rs.getString("unit_code")), jobCardId, rawMaterialItemId.toString()).stream().findFirst();
    }

    @Override
    @Transactional(readOnly = true)
    public java.util.List<JobCardReference> findIssueableJobCards() {
        return jobs.findAllByStatusInOrderByCreatedAtDesc(java.util.List.of("PLANNED", "IN_PROGRESS"))
                .stream().map(job -> new JobCardReference(job.getId(), job.getJobCardNumber(), job.getStatus(), job.getCancellationHoldId(), job.isMaterialReady(), job.isSalesOrderReviewRequired()))
                .toList();
    }
}
