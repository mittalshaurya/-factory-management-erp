package com.factoryerp.quality.glue;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class GlueInspectionService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public GlueInspectionService(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Transactional
    public GlueInspectionView submit(GlueInspectionSubmission submission, UUID preparedByAccountId) {
        if (submission.entries().size() != 12) {
            throw new IllegalArgumentException("Glue Inspection requires twelve hourly rows.");
        }
        Set<Integer> rowNumbers = new HashSet<>();
        for (GlueInspectionEntryInput entry : submission.entries()) {
            if (!rowNumbers.add(entry.rowNumber())) {
                throw new IllegalArgumentException("Glue Inspection row numbers must be unique.");
            }
        }
        for (int row = 1; row <= 12; row++) {
            if (!rowNumbers.contains(row)) {
                throw new IllegalArgumentException("Glue Inspection must contain rows 1 through 12.");
            }
        }

        UUID reportId = UUID.randomUUID();
        Instant createdAt = Instant.now();
        jdbc.update("""
                INSERT INTO glue_inspection_reports
                    (id, report_date, prepared_by_account_id, authorised_by_label)
                VALUES (?, ?, ?, ?)
                """, reportId, submission.reportDate(), preparedByAccountId,
                trimToNull(submission.authorisedByLabel()));

        for (GlueInspectionEntryInput entry : submission.entries()) {
            jdbc.update("""
                    INSERT INTO glue_inspection_entries
                        (id, glue_report_id, row_number, time_label, starch_value, castic_value,
                         borex_value, water_value, tank_viscosity, jel_point_value,
                         tank_temperature, corrugation_viscosity, panel_temperature,
                         item_name, production_value)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """, UUID.randomUUID(), reportId, entry.rowNumber(), entry.timeLabel().trim(),
                    trimToNull(entry.starchValue()), trimToNull(entry.casticValue()),
                    trimToNull(entry.borexValue()), trimToNull(entry.waterValue()),
                    trimToNull(entry.tankViscosity()), trimToNull(entry.jelPointValue()),
                    trimToNull(entry.tankTemperature()), trimToNull(entry.corrugationViscosity()),
                    trimToNull(entry.panelTemperature()), trimToNull(entry.itemName()),
                    trimToNull(entry.productionValue()));
        }

        audit.record(preparedByAccountId, "QUALITY_GLUE_INSPECTION_SUBMITTED",
                "GLUE_INSPECTION_REPORT", reportId, "Glue Inspection submitted", null,
                Map.of("reportDate", submission.reportDate().toString(), "entryCount", 12));
        return get(reportId);
    }

    @Transactional(readOnly = true)
    public List<GlueInspectionView> list(LocalDate reportDate) {
        List<UUID> ids;
        if (reportDate == null) {
            ids = jdbc.query("SELECT id FROM glue_inspection_reports ORDER BY report_date DESC, created_at DESC",
                    (rs, row) -> rs.getObject("id", UUID.class));
        } else {
            ids = jdbc.query("""
                    SELECT id FROM glue_inspection_reports
                    WHERE report_date = ?
                    ORDER BY created_at DESC
                    """, (rs, row) -> rs.getObject("id", UUID.class), reportDate);
        }
        return ids.stream().map(this::get).toList();
    }

    @Transactional(readOnly = true)
    public GlueInspectionView get(UUID reportId) {
        List<GlueInspectionView> reports = jdbc.query("""
                SELECT id, report_date, prepared_by_account_id, authorised_by_label, created_at
                FROM glue_inspection_reports WHERE id = ?
                """, (rs, row) -> new GlueInspectionView(
                rs.getObject("id", UUID.class),
                rs.getDate("report_date").toLocalDate(),
                rs.getObject("prepared_by_account_id", UUID.class),
                rs.getString("authorised_by_label"),
                rs.getTimestamp("created_at").toInstant(),
                List.of()), reportId);
        if (reports.isEmpty()) throw new NotFoundException("Glue Inspection report not found.");

        List<GlueInspectionEntryView> entries = jdbc.query("""
                SELECT id, row_number, time_label, starch_value, castic_value, borex_value,
                       water_value, tank_viscosity, jel_point_value, tank_temperature,
                       corrugation_viscosity, panel_temperature, item_name, production_value
                FROM glue_inspection_entries
                WHERE glue_report_id = ?
                ORDER BY row_number
                """, (rs, row) -> new GlueInspectionEntryView(
                rs.getObject("id", UUID.class), rs.getInt("row_number"), rs.getString("time_label"),
                rs.getString("starch_value"), rs.getString("castic_value"), rs.getString("borex_value"),
                rs.getString("water_value"), rs.getString("tank_viscosity"), rs.getString("jel_point_value"),
                rs.getString("tank_temperature"), rs.getString("corrugation_viscosity"),
                rs.getString("panel_temperature"), rs.getString("item_name"), rs.getString("production_value")),
                reportId);
        GlueInspectionView report = reports.getFirst();
        return new GlueInspectionView(report.id(), report.reportDate(), report.preparedByAccountId(),
                report.authorisedByLabel(), report.createdAt(), entries);
    }

    private static String trimToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
