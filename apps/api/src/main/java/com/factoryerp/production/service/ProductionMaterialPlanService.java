package com.factoryerp.production.service;

import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.masterdata.ProductionItemClassificationLookup;
import com.factoryerp.integration.warehouse.ProductionWarehouseMaterialIssueLookup;
import com.factoryerp.production.domain.ProductionJobCard;
import com.factoryerp.production.repository.ProductionJobCardRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/** Derives a Job Card's planned material requirements from its immutable Box Specification snapshot. */
@Service
public class ProductionMaterialPlanService {
    private final ProductionJobCardRepository jobs;
    private final JdbcTemplate jdbc;
    private final ProductionWarehouseMaterialIssueLookup warehouse;
    private final ProductionItemClassificationLookup masterData;

    public ProductionMaterialPlanService(ProductionJobCardRepository jobs, JdbcTemplate jdbc,
            ProductionWarehouseMaterialIssueLookup warehouse,
            ProductionItemClassificationLookup masterData) {
        this.jobs = jobs;
        this.jdbc = jdbc;
        this.warehouse = warehouse;
        this.masterData = masterData;
    }

    @Transactional(readOnly = true)
    public void validateFinishedGood(UUID finishedGoodItemId) {
        var item = masterData.findActiveItem(finishedGoodItemId)
                .orElseThrow(() -> new NotFoundException("The mapped Finished Good item is missing or inactive."));
        if (!"FINISHED_GOOD".equals(item.itemType()) || !"BOX".equalsIgnoreCase(item.baseUnitCode())) {
            throw new ConflictException("The mapped Finished Good item must remain active, classified as Finished Good, and use BOX as its base unit.");
        }
    }

    @Transactional(readOnly = true)
    public void validateBillOfMaterials(String specificationSnapshot) {
        List<BomLine> lines = jdbc.query("""
                SELECT line ->> 'rawMaterialItemId' AS item_id,
                       COALESCE(line ->> 'itemCode', '') AS item_code,
                       COALESCE(line ->> 'itemName', '') AS item_name,
                       (line ->> 'quantityPerFinishedBox')::numeric AS quantity_per_box,
                       line ->> 'unitCode' AS unit_code
                FROM jsonb_array_elements(
                    COALESCE(?::jsonb #> '{attributes,billOfMaterials}', '[]'::jsonb)
                ) AS line
                """, (rs, row) -> new BomLine(
                UUID.fromString(rs.getString("item_id")),
                rs.getString("item_code"), rs.getString("item_name"),
                rs.getBigDecimal("quantity_per_box"), rs.getString("unit_code")), specificationSnapshot);
        if (lines.isEmpty()) throw new ConflictException("The selected Box Specification has no BOM lines.");
        java.util.Set<UUID> unique = new java.util.HashSet<>();
        for (BomLine line : lines) {
            if (!unique.add(line.itemId()) || line.quantityPerBox() == null
                    || line.quantityPerBox().signum() <= 0 || line.unitCode() == null || line.unitCode().isBlank()) {
                throw new ConflictException("The selected Box Specification contains an invalid or duplicate BOM line.");
            }
            var item = masterData.findActiveItem(line.itemId())
                    .orElseThrow(() -> new ConflictException("A BOM Raw Material is missing or inactive in Master Data."));
            if (!"RAW_MATERIAL".equals(item.itemType())
                    || !item.baseUnitCode().equalsIgnoreCase(line.unitCode())) {
                throw new ConflictException("A BOM line no longer matches its active Raw Material classification/base unit.");
            }
        }
    }

    @Transactional(readOnly = true)
    public MaterialPlanView getPlan(UUID jobCardId) {
        ProductionJobCard job = jobs.findById(jobCardId)
                .orElseThrow(() -> new NotFoundException("Production Job Card not found."));
        List<BomLine> lines = jdbc.query("""
                SELECT line ->> 'rawMaterialItemId' AS item_id,
                       COALESCE(line ->> 'itemCode', '') AS item_code,
                       COALESCE(line ->> 'itemName', '') AS item_name,
                       (line ->> 'quantityPerFinishedBox')::numeric AS quantity_per_box,
                       line ->> 'unitCode' AS unit_code
                FROM production_job_cards jc
                CROSS JOIN LATERAL jsonb_array_elements(
                    COALESCE(jc.specification_snapshot::jsonb #> '{attributes,billOfMaterials}', '[]'::jsonb)
                ) AS line
                WHERE jc.id = ?
                ORDER BY COALESCE(line ->> 'itemCode', ''), line ->> 'rawMaterialItemId'
                """, (rs, row) -> new BomLine(
                UUID.fromString(rs.getString("item_id")),
                rs.getString("item_code"),
                rs.getString("item_name"),
                rs.getBigDecimal("quantity_per_box"),
                rs.getString("unit_code")), jobCardId);
        if (lines.isEmpty()) {
            throw new ConflictException("This Job Card's immutable Box Specification has no Bill of Materials.");
        }

        Map<UUID, BigDecimal> issued = new LinkedHashMap<>();
        for (var movement : warehouse.listMaterialIssues(jobCardId)) {
            BigDecimal sign = "ISSUE".equals(movement.movementType()) ? BigDecimal.ONE
                    : "REVERSAL".equals(movement.movementType()) ? BigDecimal.ONE.negate() : BigDecimal.ZERO;
            if (sign.signum() != 0) {
                issued.merge(movement.itemId(), movement.quantity().multiply(sign), BigDecimal::add);
            }
        }

        List<MaterialRequirementView> requirements = new ArrayList<>();
        boolean masterDataValid = true;
        for (BomLine line : lines) {
            BigDecimal planned = line.quantityPerBox().multiply(job.getPlannedQuantity())
                    .setScale(6, RoundingMode.HALF_UP);
            BigDecimal netIssued = issued.getOrDefault(line.itemId(), BigDecimal.ZERO);
            var item = masterData.findActiveItem(line.itemId()).orElse(null);
            String itemStatus = "VALID";
            if (item == null) itemStatus = "MISSING_OR_INACTIVE";
            else if (!"RAW_MATERIAL".equals(item.itemType())) itemStatus = "NOT_RAW_MATERIAL";
            else if (!item.baseUnitCode().equalsIgnoreCase(line.unitCode())) itemStatus = "BASE_UNIT_CHANGED";
            if (!"VALID".equals(itemStatus)) masterDataValid = false;
            requirements.add(new MaterialRequirementView(line.itemId(), line.itemCode(), line.itemName(),
                    line.quantityPerBox(), line.unitCode(), planned, netIssued,
                    planned.subtract(netIssued), itemStatus));
        }
        return new MaterialPlanView(job.getId(), job.getJobCardNumber(), job.getPlannedQuantity(),
                "BOX", job.getQuantityUnit(), job.isBufferStock(), masterDataValid, List.copyOf(requirements),
                "Issued quantity is Warehouse material issued to this Job Card net of reversals; it is not a claim of actual consumption.");
    }

    private record BomLine(UUID itemId, String itemCode, String itemName,
            BigDecimal quantityPerBox, String unitCode) {}

    public record MaterialRequirementView(UUID rawMaterialItemId, String itemCode, String itemName,
            BigDecimal quantityPerFinishedBox, String unitCode, BigDecimal plannedQuantity,
            BigDecimal netIssuedQuantity, BigDecimal remainingToIssue, String masterDataStatus) {}

    public record MaterialPlanView(UUID jobCardId, String jobCardNumber, BigDecimal plannedFinishedBoxQuantity,
            String finishedBoxUnit, String corrugatedWipUnit, boolean bufferStock, boolean masterDataValid,
            List<MaterialRequirementView> requirements, String issuedQuantityNote) {}
}
