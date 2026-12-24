package com.factoryerp.quality.sourceforms;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import tools.jackson.core.JacksonException;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class QualitySourceFormService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final JsonMapper mapper;

    public QualitySourceFormService(JdbcTemplate jdbc, AuditService audit, JsonMapper mapper) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.mapper = mapper;
    }

    @Transactional
    public QualityPdiView submitPdi(QualityPdiSubmission s, UUID actorId) {
        validatePdiChecklist(s.boxChecks(), Set.of("damaged_boxes", "mixed_dirty_boxes",
                "bird_dropping_contamination", "wet_boxes"), "box");
        validatePdiChecklist(s.vehicleChecks(), Set.of("truck_cleanliness", "truck_condition",
                "truck_dryness", "vehicle_suitability", "box_height", "tarpaulin_condition",
                "ropes_strapping_condition", "rope_length"), "vehicle");
        validatePdiDefectCounts(s.defectCounts());
        if (s.productionDate() != null && s.dispatchDate() != null
                && s.dispatchDate().isBefore(s.productionDate())) {
            throw new IllegalArgumentException("Dispatch date cannot be before production date.");
        }
        UUID id = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO quality_pdi_reports
                (id, report_date, customer_name, product_name, production_date, dispatch_date,
                 invoice_number, truck_number, box_checks, vehicle_checks, defect_counts, checker_account_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?::jsonb, ?::jsonb, ?::jsonb, ?)
                """, id, s.dispatchDate(), clean(s.customerName()), clean(s.productName()),
                s.productionDate(), s.dispatchDate(), clean(s.invoiceNumber()), clean(s.truckNumber()),
                json(s.boxChecks()), json(s.vehicleChecks()), json(s.defectCounts()), actorId);
        audit.record(actorId, "QUALITY_PDI_SUBMITTED", "QUALITY_PDI_REPORT", id,
                "Pre-dispatch inspection submitted", null,
                Map.of("dispatchDate", s.dispatchDate().toString()));
        return getPdi(id);
    }

    @Transactional(readOnly = true)
    public List<QualityPdiView> listPdi(LocalDate dispatchDate, String search) {
        StringBuilder sql = new StringBuilder(
                "SELECT r.*, a.username AS checker_username FROM quality_pdi_reports r JOIN user_accounts a ON a.id = r.checker_account_id WHERE 1 = 1");
        List<Object> arguments = new ArrayList<>();
        if (dispatchDate != null) {
            sql.append(" AND r.report_date = ?");
            arguments.add(dispatchDate);
        }
        String term = clean(search);
        if (term != null) {
            if (term.length() > 120) throw new IllegalArgumentException("PDI search text must not exceed 120 characters.");
            String pattern = "%" + term + "%";
            sql.append("""
                     AND (COALESCE(r.customer_name, '') ILIKE ?
                       OR COALESCE(r.product_name, '') ILIKE ?
                       OR COALESCE(r.invoice_number, '') ILIKE ?
                       OR COALESCE(r.truck_number, '') ILIKE ?)
                    """);
            arguments.addAll(List.of(pattern, pattern, pattern, pattern));
        }
        sql.append(" ORDER BY r.report_date DESC, r.created_at DESC");
        return jdbc.query(sql.toString(), (rs, row) -> new QualityPdiView(
                rs.getObject("id", UUID.class), rs.getString("customer_name"), rs.getString("product_name"),
                rs.getDate("production_date") == null ? null : rs.getDate("production_date").toLocalDate(),
                rs.getDate("dispatch_date") == null ? null : rs.getDate("dispatch_date").toLocalDate(),
                rs.getString("invoice_number"), rs.getString("truck_number"), rs.getString("checker_username"),
                parseMap(rs.getString("box_checks")), parseMap(rs.getString("vehicle_checks")),
                parseMap(rs.getString("defect_counts")), rs.getObject("checker_account_id", UUID.class),
                rs.getTimestamp("created_at").toInstant()), arguments.toArray());
    }

    @Transactional(readOnly = true)
    public QualityPdiView getPdi(UUID id) {
        List<QualityPdiView> rows = jdbc.query("""
                SELECT r.*, a.username AS checker_username FROM quality_pdi_reports r JOIN user_accounts a ON a.id = r.checker_account_id WHERE r.id = ?
                """, (rs, row) -> new QualityPdiView(
                rs.getObject("id", UUID.class), rs.getString("customer_name"), rs.getString("product_name"),
                rs.getDate("production_date") == null ? null : rs.getDate("production_date").toLocalDate(),
                rs.getDate("dispatch_date") == null ? null : rs.getDate("dispatch_date").toLocalDate(),
                rs.getString("invoice_number"), rs.getString("truck_number"), rs.getString("checker_username"),
                parseMap(rs.getString("box_checks")), parseMap(rs.getString("vehicle_checks")),
                parseMap(rs.getString("defect_counts")), rs.getObject("checker_account_id", UUID.class),
                rs.getTimestamp("created_at").toInstant()), id);
        if (rows.isEmpty()) throw new NotFoundException("PDI report not found.");
        return rows.getFirst();
    }

    @Transactional
    public IncomingKraftPaperView submitIncomingKraft(IncomingKraftPaperSubmission s, UUID actorId) {
        if (s.reels() == null || s.reels().isEmpty()) {
            throw new IllegalArgumentException("At least one reel row is required.");
        }
        var seen = new java.util.HashSet<Integer>();
        for (IncomingKraftPaperReelInput reel : s.reels()) {
            if (!seen.add(reel.rowNumber())) throw new IllegalArgumentException("Reel row numbers must be unique.");
        }
        UUID id = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO incoming_kraft_paper_reports
                (id, report_date, mill_name, invoice_packing_slip, received_date, mentioned_gsm,
                 mentioned_bf, average_gsm, cobb_value, rct_value, ash_percentage, inspector_account_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, s.receivedDate(), clean(s.millName()), clean(s.invoicePackingSlip()),
                s.receivedDate(), clean(s.mentionedGsm()), clean(s.mentionedBf()), clean(s.averageGsm()),
                clean(s.cobbValue()), clean(s.rctValue()), clean(s.ashPercentage()), actorId);
        for (IncomingKraftPaperReelInput reel : s.reels()) {
            jdbc.update("""
                    INSERT INTO incoming_kraft_paper_reels
                    (id, report_id, row_number, reel_number, size_inch, weight_kg, actual_gsm, actual_bf)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """, UUID.randomUUID(), id, reel.rowNumber(), clean(reel.reelNumber()),
                    clean(reel.sizeInch()), clean(reel.weightKg()), clean(reel.actualGsm()), clean(reel.actualBf()));
        }
        audit.record(actorId, "QUALITY_INCOMING_KRAFT_PAPER_SUBMITTED", "INCOMING_KRAFT_PAPER_REPORT", id,
                "Incoming kraft paper inspection submitted", null,
                Map.of("receivedDate", s.receivedDate().toString(), "reelRows", s.reels().size()));
        return getIncomingKraft(id);
    }

    @Transactional(readOnly = true)
    public List<IncomingKraftPaperView> listIncomingKraft(LocalDate receivedDate, String search) {
        StringBuilder sql = new StringBuilder("""
                SELECT r.*, a.username AS inspector_username, reel.row_number, reel.reel_number, reel.size_inch, reel.weight_kg,
                       reel.actual_gsm, reel.actual_bf
                FROM incoming_kraft_paper_reports r
                JOIN user_accounts a ON a.id = r.inspector_account_id
                LEFT JOIN incoming_kraft_paper_reels reel ON reel.report_id = r.id
                WHERE 1 = 1
                """);
        List<Object> arguments = new ArrayList<>();
        if (receivedDate != null) {
            sql.append(" AND r.report_date = ?");
            arguments.add(receivedDate);
        }
        String term = clean(search);
        if (term != null) {
            if (term.length() > 120) throw new IllegalArgumentException("Incoming kraft search text must not exceed 120 characters.");
            String pattern = "%" + term + "%";
            sql.append("""
                     AND (COALESCE(r.mill_name, '') ILIKE ?
                       OR COALESCE(r.invoice_packing_slip, '') ILIKE ?
                       OR EXISTS (SELECT 1 FROM incoming_kraft_paper_reels search_reel
                                  WHERE search_reel.report_id = r.id
                                    AND COALESCE(search_reel.reel_number, '') ILIKE ?))
                    """);
            arguments.addAll(List.of(pattern, pattern, pattern));
        }
        sql.append(" ORDER BY r.report_date DESC, r.created_at DESC, reel.row_number");
        List<IncomingKraftPaperView> reports = jdbc.query(sql.toString(), rs -> {
            Map<UUID, IncomingKraftPaperAccumulator> grouped = new LinkedHashMap<>();
            while (rs.next()) {
                UUID id = rs.getObject("id", UUID.class);
                IncomingKraftPaperAccumulator report = grouped.get(id);
                if (report == null) {
                    report = new IncomingKraftPaperAccumulator(
                            id, rs.getString("mill_name"),
                            rs.getString("invoice_packing_slip"), rsDateNullable(rs, "received_date"),
                            rs.getString("mentioned_gsm"), rs.getString("mentioned_bf"),
                            rs.getString("average_gsm"), rs.getString("cobb_value"),
                            rs.getString("rct_value"), rs.getString("ash_percentage"),
                            rs.getObject("inspector_account_id", UUID.class), rs.getString("inspector_username"),
                            rs.getTimestamp("created_at").toInstant());
                    grouped.put(id, report);
                }
                if (rs.getObject("row_number") != null) {
                    report.reels.add(new IncomingKraftPaperReelInput(
                            rs.getInt("row_number"), rs.getString("reel_number"),
                            rs.getString("size_inch"), rs.getString("weight_kg"),
                            rs.getString("actual_gsm"), rs.getString("actual_bf")));
                }
            }
            return grouped.values().stream().map(IncomingKraftPaperAccumulator::toView).toList();
        }, arguments.toArray());
        return reports;
    }

    @Transactional(readOnly = true)
    public IncomingKraftPaperView getIncomingKraft(UUID id) {
        List<IncomingKraftPaperView> rows = jdbc.query("""
                SELECT r.*, a.username AS inspector_username FROM incoming_kraft_paper_reports r JOIN user_accounts a ON a.id = r.inspector_account_id WHERE r.id = ?
                """, (rs, row) -> new IncomingKraftPaperView(
                rs.getObject("id", UUID.class), rs.getString("mill_name"), rs.getString("invoice_packing_slip"),
                rs.getDate("received_date") == null ? null : rs.getDate("received_date").toLocalDate(),
                rs.getString("mentioned_gsm"), rs.getString("mentioned_bf"), rs.getString("average_gsm"),
                rs.getString("cobb_value"), rs.getString("rct_value"), rs.getString("ash_percentage"),
                rs.getObject("inspector_account_id", UUID.class), rs.getString("inspector_username"), rs.getTimestamp("created_at").toInstant(),
                List.of()), id);
        if (rows.isEmpty()) throw new NotFoundException("Incoming kraft paper report not found.");
        List<IncomingKraftPaperReelInput> reels = jdbc.query("""
                SELECT row_number, reel_number, size_inch, weight_kg, actual_gsm, actual_bf
                FROM incoming_kraft_paper_reels WHERE report_id = ? ORDER BY row_number
                """, (rs, row) -> new IncomingKraftPaperReelInput(rs.getInt("row_number"),
                rs.getString("reel_number"), rs.getString("size_inch"), rs.getString("weight_kg"),
                rs.getString("actual_gsm"), rs.getString("actual_bf")), id);
        IncomingKraftPaperView r = rows.getFirst();
        return new IncomingKraftPaperView(r.id(), r.millName(), r.invoicePackingSlip(),
                r.receivedDate(), r.mentionedGsm(), r.mentionedBf(), r.averageGsm(), r.cobbValue(),
                r.rctValue(), r.ashPercentage(), r.inspectorAccountId(), r.inspectorUsername(), r.createdAt(), reels);
    }

    private static java.time.LocalDate rsDateNullable(java.sql.ResultSet rs, String column) {
        try {
            java.sql.Date value = rs.getDate(column);
            return value == null ? null : value.toLocalDate();
        } catch (java.sql.SQLException ex) {
            throw new org.springframework.dao.DataRetrievalFailureException("Could not read Quality date.", ex);
        }
    }

    private static final class IncomingKraftPaperAccumulator {
        private final UUID id;
        private final String millName, invoice, mentionedGsm, mentionedBf, averageGsm, cobb, rct, ash;
        private final java.time.LocalDate receivedDate;
        private final UUID inspectorId;
        private final String inspectorUsername;
        private final java.time.Instant createdAt;
        private final List<IncomingKraftPaperReelInput> reels = new java.util.ArrayList<>();

        private IncomingKraftPaperAccumulator(UUID id, String millName,
                String invoice, java.time.LocalDate receivedDate, String mentionedGsm, String mentionedBf,
                String averageGsm, String cobb, String rct, String ash, UUID inspectorId,
                String inspectorUsername, java.time.Instant createdAt) {
            this.id=id; this.millName=millName; this.invoice=invoice;
            this.receivedDate=receivedDate; this.mentionedGsm=mentionedGsm; this.mentionedBf=mentionedBf;
            this.averageGsm=averageGsm; this.cobb=cobb; this.rct=rct; this.ash=ash;
            this.inspectorId=inspectorId; this.inspectorUsername=inspectorUsername; this.createdAt=createdAt;
        }
        private IncomingKraftPaperView toView() {
            return new IncomingKraftPaperView(id, millName, invoice, receivedDate,
                    mentionedGsm, mentionedBf, averageGsm, cobb, rct, ash, inspectorId, inspectorUsername, createdAt, List.copyOf(reels));
        }
    }

    private static void validatePdiDefectCounts(Map<String, Object> counts) {
        if (counts == null || counts.isEmpty()) return;
        for (Map.Entry<String, Object> entry : counts.entrySet()) {
            if (!List.of("critical", "major", "minor").contains(entry.getKey())) {
                throw new IllegalArgumentException("Defect counts may contain only Critical, Major and Minor categories.");
            }
            Object value = entry.getValue();
            if (value instanceof Number number) {
                validateWholeNonNegativeCount(number);
            } else if (value instanceof Map<?, ?> rowCounts) {
                if (rowCounts.size() > 30) {
                    throw new IllegalArgumentException("Each defect category may contain at most 30 source rows.");
                }
                Set<String> allowedRows = switch (entry.getKey()) {
                    case "critical" -> Set.of("source_wording_unclear", "low_bursting_strength",
                            "dimension_variation", "delamination");
                    case "major" -> Set.of("overlapping_flaps", "off_register_die_cutting",
                            "mixed_boxes", "improper_creasing", "less_flute_height",
                            "partition_plate_dimension_deviation");
                    case "minor" -> Set.of("off_centered_printing", "colour_or_shade_variation",
                            "transit_scuffing", "dirty_boxes");
                    default -> Set.of();
                };
                for (Map.Entry<?, ?> row : rowCounts.entrySet()) {
                    if (!(row.getKey() instanceof String label) || !allowedRows.contains(label)) {
                        throw new IllegalArgumentException("Defect row is not part of the supplied PDI form.");
                    }
                    if (row.getValue() != null) {
                        if (!(row.getValue() instanceof Number number)) {
                            throw new IllegalArgumentException("Each defect row count must be a whole, non-negative number.");
                        }
                        validateWholeNonNegativeCount(number);
                    }
                }
            } else {
                throw new IllegalArgumentException("Each defect category must contain row counts or an aggregate count.");
            }
        }
    }

    private static void validatePdiChecklist(Map<String, Object> checks, Set<String> allowedKeys, String group) {
        if (checks == null) return;
        for (Map.Entry<String, Object> entry : checks.entrySet()) {
            if (!allowedKeys.contains(entry.getKey())) {
                throw new IllegalArgumentException("Unknown PDI " + group + " checklist item.");
            }
            if (!(entry.getValue() instanceof String status)
                    || !Set.of("PASS", "FAIL", "NOT_ASSESSED").contains(status)) {
                throw new IllegalArgumentException("PDI checklist values must be PASS, FAIL or NOT_ASSESSED.");
            }
        }
    }

    private static void validateWholeNonNegativeCount(Number number) {
        long count = number.longValue();
        if (count < 0 || number.doubleValue() != (double) count) {
            throw new IllegalArgumentException("Each defect count must be a whole, non-negative number.");
        }
    }

    private String json(Map<String, Object> value) {
        try { return mapper.writeValueAsString(value == null ? Map.of() : value); }
        catch (JacksonException ex) { throw new IllegalArgumentException("Invalid checklist data.", ex); }
    }

    private Map<String, Object> parseMap(String value) {
        try { return mapper.readValue(value, new TypeReference<LinkedHashMap<String, Object>>() {}); }
        catch (JacksonException ex) { throw new IllegalStateException("Stored Quality checklist data is invalid.", ex); }
    }

    private static String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
