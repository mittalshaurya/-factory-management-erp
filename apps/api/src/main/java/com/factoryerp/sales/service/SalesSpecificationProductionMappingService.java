package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.masterdata.ProductionItemClassificationLookup;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.JacksonException;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/**
 * Stores versioned production mapping in the existing immutable Box Specification
 * attributes JSON. No second product or BOM master is created.
 */
@Service
public class SalesSpecificationProductionMappingService {
    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<>() {};
    private final JdbcTemplate jdbc;
    private final JsonMapper json;
    private final AuditService audit;
    private final ProductionItemClassificationLookup items;

    public SalesSpecificationProductionMappingService(JdbcTemplate jdbc, JsonMapper json,
            AuditService audit, ProductionItemClassificationLookup items) {
        this.jdbc = jdbc;
        this.json = json;
        this.audit = audit;
        this.items = items;
    }

    @Transactional
    public ProductionMappingView update(UUID specificationId, UUID finishedGoodItemId,
            List<MaterialLineInput> materialLines, String reason, UUID actorId) {
        String note = required(reason, 500, "Production mapping change reason");
        var master = jdbc.query("""
                SELECT specification_code, name, active
                FROM sales_box_specifications
                WHERE id = ?
                FOR UPDATE
                """, (rs, row) -> new SpecificationMaster(
                rs.getString("specification_code"), rs.getString("name"), rs.getBoolean("active")),
                specificationId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Box Specification not found."));
        if (!master.active()) throw new ConflictException("An inactive Box Specification cannot receive a Production mapping.");

        var finishedGood = items.findActiveItem(finishedGoodItemId)
                .orElseThrow(() -> new NotFoundException("Active Finished Good item was not found."));
        if (!"FINISHED_GOOD".equals(finishedGood.itemType()) || !"BOX".equalsIgnoreCase(finishedGood.baseUnitCode())) {
            throw new ConflictException("The mapped inventory item must be classified as Finished Good with base unit BOX.");
        }
        if (materialLines == null || materialLines.isEmpty() || materialLines.size() > 100) {
            throw new IllegalArgumentException("A Bill of Materials must contain between 1 and 100 raw-material lines.");
        }

        Set<UUID> seen = new HashSet<>();
        List<Map<String, Object>> bom = new ArrayList<>();
        for (MaterialLineInput line : materialLines) {
            if (line == null || line.rawMaterialItemId() == null || line.quantityPerFinishedBox() == null
                    || line.quantityPerFinishedBox().signum() <= 0 || line.unitCode() == null || line.unitCode().isBlank()) {
                throw new IllegalArgumentException("Every BOM line requires a Raw Material, positive quantity and unit.");
            }
            if (!seen.add(line.rawMaterialItemId())) {
                throw new ConflictException("A Raw Material may appear only once in a Box Specification BOM.");
            }
            var raw = items.findActiveItem(line.rawMaterialItemId())
                    .orElseThrow(() -> new NotFoundException("An active Raw Material item was not found."));
            if (!"RAW_MATERIAL".equals(raw.itemType())) {
                throw new ConflictException("Every BOM line must reference an item classified as Raw Material.");
            }
            if (!raw.baseUnitCode().equalsIgnoreCase(line.unitCode().trim())) {
                throw new ConflictException("BOM unit for " + raw.code() + " must match its Master Data base unit " + raw.baseUnitCode() + ".");
            }
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("rawMaterialItemId", raw.id().toString());
            row.put("itemCode", raw.code());
            row.put("itemName", raw.name());
            row.put("quantityPerFinishedBox", line.quantityPerFinishedBox().stripTrailingZeros().toPlainString());
            row.put("unitCode", raw.baseUnitCode());
            bom.add(Map.copyOf(row));
        }

        Map<String, Object> attributes = jdbc.query("""
                SELECT attributes::text
                FROM sales_box_specification_versions
                WHERE specification_id = ?
                ORDER BY version_number DESC
                LIMIT 1
                FOR UPDATE
                """, (rs, row) -> readAttributes(rs.getString(1)), specificationId)
                .stream().findFirst().orElseGet(LinkedHashMap::new);
        attributes.put("finishedGoodItemId", finishedGood.id().toString());
        attributes.put("finishedGoodItemCode", finishedGood.code());
        attributes.put("billOfMaterials", List.copyOf(bom));

        int nextVersion = jdbc.queryForObject("""
                SELECT COALESCE(MAX(version_number), 0) + 1
                FROM sales_box_specification_versions
                WHERE specification_id = ?
                """, Integer.class, specificationId);
        UUID versionId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sales_box_specification_versions
                    (id, specification_id, version_number, attributes, change_reason, created_by)
                VALUES (?, ?, ?, ?::jsonb, ?, ?)
                """, versionId, specificationId, nextVersion, writeAttributes(attributes), note, actorId);
        jdbc.update("""
                UPDATE sales_box_specifications
                SET updated_by = ?, updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ?
                """, actorId, specificationId);

        audit.record(actorId, "SALES_SPECIFICATION_PRODUCTION_MAPPING_UPDATED",
                "SALES_BOX_SPECIFICATION", specificationId, note, null,
                Map.of("versionId", versionId.toString(), "versionNumber", nextVersion,
                        "finishedGoodItemId", finishedGood.id().toString(),
                        "finishedGoodItemCode", finishedGood.code(),
                        "billOfMaterialsLineCount", bom.size()));
        return new ProductionMappingView(specificationId, versionId, nextVersion,
                finishedGood.id(), finishedGood.code(), List.copyOf(bom));
    }

    private Map<String, Object> readAttributes(String source) {
        try {
            return new LinkedHashMap<>(json.readValue(source, MAP_TYPE));
        } catch (JacksonException ex) {
            throw new IllegalStateException("The existing Box Specification attributes could not be read.", ex);
        }
    }

    private String writeAttributes(Map<String, Object> attributes) {
        try {
            return json.writeValueAsString(attributes);
        } catch (JacksonException ex) {
            throw new IllegalStateException("The Production mapping could not be encoded.", ex);
        }
    }

    private static String required(String value, int max, String label) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required.");
        String clean = value.trim();
        if (clean.length() > max) throw new IllegalArgumentException(label + " cannot exceed " + max + " characters.");
        return clean;
    }

    private record SpecificationMaster(String code, String name, boolean active) {}
    public record MaterialLineInput(UUID rawMaterialItemId, BigDecimal quantityPerFinishedBox, String unitCode) {}
    public record ProductionMappingView(UUID specificationId, UUID versionId, int versionNumber,
            UUID finishedGoodItemId, String finishedGoodItemCode, List<Map<String, Object>> billOfMaterials) {}
}
