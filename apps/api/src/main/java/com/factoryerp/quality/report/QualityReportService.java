package com.factoryerp.quality.report;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.quality.catalog.QualityFieldDefinition;
import com.factoryerp.quality.catalog.QualityFormCatalog;
import com.factoryerp.quality.catalog.QualityFormDefinition;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class QualityReportService {
    private static final String REPORT_SELECT = """
            SELECT id, form_type, report_date, job_card_reference, job_name,
                   batch_reference, shift_label, report_time, inspector_account_id,
                   status, submitted_at
            FROM quality_reports
            """;

    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public QualityReportService(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Transactional
    public QualityReportView submit(QualityReportSubmission submission, UUID inspectorAccountId) {
        QualityFormDefinition definition = QualityFormCatalog.get(submission.formType());
        Map<String, QualityFieldDefinition> allowedParameters = definition.parameters().stream()
                .collect(Collectors.toMap(QualityFieldDefinition::code, Function.identity()));

        Map<String, List<QualityObservationInput>> grouped = submission.observations().stream()
                .collect(Collectors.groupingBy(QualityObservationInput::parameterCode,
                        LinkedHashMap::new, Collectors.toList()));

        if (grouped.isEmpty()) throw new IllegalArgumentException("At least one parameter must be inspected.");
        for (Map.Entry<String, List<QualityObservationInput>> entry : grouped.entrySet()) {
            if (!allowedParameters.containsKey(entry.getKey())) {
                throw new IllegalArgumentException("Unknown parameter for this form: " + entry.getKey());
            }
            if (entry.getValue().size() != 5) {
                throw new IllegalArgumentException("Each inspected parameter must contain exactly five observations.");
            }
            boolean[] slots = new boolean[6];
            for (QualityObservationInput observation : entry.getValue()) {
                int slot = observation.observationSlot();
                if (slots[slot]) throw new IllegalArgumentException("Observation slots must be unique for each parameter.");
                slots[slot] = true;
                if ((observation.valueText() == null || observation.valueText().isBlank())
                        && observation.valueNumeric() == null) {
                    throw new IllegalArgumentException("Each observation must contain a text or numeric value.");
                }
            }
            for (int slot = 1; slot <= 5; slot++) {
                if (!slots[slot]) throw new IllegalArgumentException("Each inspected parameter must contain observation slots 1 through 5.");
            }
        }

        UUID reportId = UUID.randomUUID();
        Instant submittedAt = Instant.now();
        jdbc.update("""
                INSERT INTO quality_reports
                    (id, form_type, report_date, job_card_reference, job_name,
                     batch_reference, shift_label, report_time, inspector_account_id,
                     status, submitted_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'SUBMITTED', ?)
                """,
                reportId, submission.formType().name(), submission.reportDate(),
                submission.jobCardReference().trim(), trimToNull(submission.jobName()),
                trimToNull(submission.batchReference()), trimToNull(submission.shiftLabel()),
                trimToNull(submission.reportTime()), inspectorAccountId, Timestamp.from(submittedAt));

        List<QualityObservationView> savedObservations = new ArrayList<>();
        for (Map.Entry<String, List<QualityObservationInput>> entry : grouped.entrySet()) {
            QualityFieldDefinition field = allowedParameters.get(entry.getKey());
            for (QualityObservationInput observation : entry.getValue()) {
                jdbc.update("""
                        INSERT INTO quality_observations
                            (id, report_id, parameter_code, parameter_label, observation_slot,
                             value_text, value_numeric, source_specification, test_method, deviation_status)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'NOT_ASSESSED')
                        """,
                        UUID.randomUUID(), reportId, field.code(), field.label(),
                        observation.observationSlot(), trimToNull(observation.valueText()),
                        observation.valueNumeric(), emptyToNull(field.sourceSpecification()),
                        emptyToNull(field.testMethod()));
            }
        }

        Map<String, Object> auditData = new LinkedHashMap<>();
        auditData.put("formType", submission.formType().name());
        auditData.put("jobCardReference", submission.jobCardReference().trim());
        auditData.put("observationCount", submission.observations().size());
        audit.record(inspectorAccountId, "QUALITY_REPORT_SUBMITTED", "QUALITY_REPORT",
                reportId, "Quality inspection report submitted", null, auditData);

        return get(reportId);
    }

    @Transactional(readOnly = true)
    public QualityReportView get(UUID reportId) {
        List<QualityReportView> reports = jdbc.query(REPORT_SELECT + " WHERE id = ?",
                (rs, row) -> new QualityReportView(
                        rs.getObject("id", UUID.class),
                        rs.getString("form_type"),
                        rs.getDate("report_date").toLocalDate(),
                        rs.getString("job_card_reference"),
                        rs.getString("job_name"),
                        rs.getString("batch_reference"),
                        rs.getString("shift_label"),
                        rs.getString("report_time"),
                        rs.getObject("inspector_account_id", UUID.class),
                        rs.getString("status"),
                        rs.getTimestamp("submitted_at").toInstant(),
                        List.of()),
                reportId);
        if (reports.isEmpty()) throw new NotFoundException("Quality report not found.");

        List<QualityObservationView> observations = jdbc.query("""
                SELECT parameter_code, parameter_label, observation_slot, value_text,
                       value_numeric, source_specification, test_method, deviation_status,
                       deviation_note, observed_at
                FROM quality_observations
                WHERE report_id = ?
                ORDER BY parameter_code, observation_slot
                """,
                (rs, row) -> new QualityObservationView(
                        rs.getString("parameter_code"),
                        rs.getString("parameter_label"),
                        rs.getInt("observation_slot"),
                        rs.getString("value_text"),
                        rs.getBigDecimal("value_numeric"),
                        rs.getString("source_specification"),
                        rs.getString("test_method"),
                        rs.getString("deviation_status"),
                        rs.getString("deviation_note"),
                        rs.getTimestamp("observed_at") == null ? null : rs.getTimestamp("observed_at").toInstant()),
                reportId);

        QualityReportView report = reports.getFirst();
        return new QualityReportView(report.id(), report.formType(), report.reportDate(),
                report.jobCardReference(), report.jobName(), report.batchReference(),
                report.shiftLabel(), report.reportTime(), report.inspectorAccountId(),
                report.status(), report.submittedAt(), observations);
    }

    private static String trimToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    private static String emptyToNull(String value) {
        return value == null || value.isBlank() ? null : value;
    }
}
