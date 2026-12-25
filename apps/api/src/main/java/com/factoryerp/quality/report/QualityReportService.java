package com.factoryerp.quality.report;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.common.FactoryBusinessDate;
import com.factoryerp.common.ConflictException;
import com.factoryerp.integration.production.ProductionJobCardLookup;
import tools.jackson.core.type.TypeReference;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;
import com.factoryerp.quality.catalog.QualityFieldDefinition;
import com.factoryerp.quality.catalog.QualityFormCatalog;
import com.factoryerp.quality.catalog.QualityFormDefinition;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Timestamp;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.HashMap;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class QualityReportService {
    private static final String REPORT_SELECT = """
            SELECT id, form_type, report_date, job_card_reference, job_name,
                   batch_reference, shift_label, report_time, header_data, inspector_account_id,
                   status, submitted_at
            FROM quality_reports
            """;

    private final JdbcTemplate jdbc;
    private final AuditService audit;
    private final JsonMapper objectMapper;
    private final ProductionJobCardLookup productionJobs;

    public QualityReportService(JdbcTemplate jdbc, AuditService audit, JsonMapper objectMapper,
                                ProductionJobCardLookup productionJobs) {
        this.jdbc = jdbc;
        this.audit = audit;
        this.objectMapper = objectMapper;
        this.productionJobs = productionJobs;
    }

    @Transactional
    public QualityReportView submit(QualityReportSubmission submission, UUID inspectorAccountId) {
        QualityFormDefinition definition = QualityFormCatalog.get(submission.formType());
        if (!definition.jobCardRequired() || definition.timeSeries() || definition.observationSlots() != 5) {
            throw new IllegalArgumentException(
                    "This endpoint accepts only the four job-level inspection forms. Use the dedicated Glue Inspection or Calibration workflow.");
        }
        ProductionJobCardLookup.JobCardReference productionJob = productionJobs
                .findJobCardByNumber(submission.jobCardReference().trim())
                .orElseThrow(() -> new NotFoundException("Production Job Card was not found."));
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
                        && observation.valueNumeric() == null
                        && observation.deviationStatus() != QualityDeviationStatus.NOT_APPLICABLE) {
                    throw new IllegalArgumentException("Each observation must contain a text or numeric value unless marked not applicable.");
                }
            }
            for (int slot = 1; slot <= 5; slot++) {
                if (!slots[slot]) throw new IllegalArgumentException("Each inspected parameter must contain observation slots 1 through 5.");
            }
        }

        Map<Integer, Instant> sampleTimes = new HashMap<>();
        for (QualityObservationInput observation : submission.observations()) {
            Instant observedAt = observation.observedAt();
            if (observedAt == null) continue;
            int slot = observation.observationSlot();
            Instant existing = sampleTimes.putIfAbsent(slot, observedAt);
            if (existing != null && !existing.equals(observedAt)) {
                throw new IllegalArgumentException("All parameters in the same sample slot must use the same observation time.");
            }
            boolean reusedByAnotherSlot = sampleTimes.entrySet().stream()
                    .anyMatch(entry -> entry.getKey() != slot && entry.getValue().equals(observedAt));
            if (reusedByAnotherSlot) {
                throw new IllegalArgumentException("Sample observation times must be distinct.");
            }
        }
        List<Map.Entry<Integer, Instant>> orderedSampleTimes = sampleTimes.entrySet().stream()
                .sorted(Map.Entry.comparingByKey()).toList();
        Instant previousSampleTime = null;
        for (Map.Entry<Integer, Instant> sampleTime : orderedSampleTimes) {
            if (previousSampleTime != null && !sampleTime.getValue().isAfter(previousSampleTime)) {
                throw new IllegalArgumentException("Sample observation times must be in increasing order.");
            }
            previousSampleTime = sampleTime.getValue();
        }

        List<QualityObservationInput> failed = submission.observations().stream()
                .filter(observation -> observation.deviationStatus() == QualityDeviationStatus.FAIL)
                .toList();
        boolean flagged = !failed.isEmpty();
        String reportStatus = flagged ? "FLAGGED" : "SUBMITTED";
        Instant submittedAt = Instant.now();
        UUID reportId = UUID.randomUUID();

        jdbc.update("""
                INSERT INTO quality_reports
                    (id, form_type, report_date, job_card_reference, job_name,
                     batch_reference, shift_label, report_time, header_data, inspector_account_id,
                     status, submitted_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?::jsonb, ?, ?, ?)
                """,
                reportId, submission.formType().name(), submission.reportDate(),
                productionJob.jobCardNumber(), trimToNull(submission.jobName()),
                trimToNull(submission.batchReference()), trimToNull(submission.shiftLabel()),
                trimToNull(submission.reportTime()), headerDataJson(submission.remarks()),
                inspectorAccountId, reportStatus, Timestamp.from(submittedAt));

        for (Map.Entry<String, List<QualityObservationInput>> entry : grouped.entrySet()) {
            QualityFieldDefinition field = allowedParameters.get(entry.getKey());
            for (QualityObservationInput observation : entry.getValue()) {
                QualityDeviationStatus deviation = observation.deviationStatus() == null
                        ? QualityDeviationStatus.NOT_ASSESSED : observation.deviationStatus();
                jdbc.update("""
                        INSERT INTO quality_observations
                            (id, report_id, parameter_code, parameter_label, observation_slot,
                             value_text, value_numeric, source_specification, test_method,
                             deviation_status, deviation_note, observed_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                        UUID.randomUUID(), reportId, field.code(), field.label(),
                        observation.observationSlot(), trimToNull(observation.valueText()),
                        observation.valueNumeric(), emptyToNull(field.sourceSpecification()),
                        emptyToNull(field.testMethod()), deviation.name(), trimToNull(observation.deviationNote()),
                        observation.observedAt() == null ? null : Timestamp.from(observation.observedAt()));
            }
        }

        if (flagged) {
            String reason = failed.stream()
                    .map(observation -> observation.parameterCode() + " observation " + observation.observationSlot())
                    .collect(Collectors.joining(", ", "Inspector flagged failed observations: ", "."));
            jdbc.update("""
                    INSERT INTO quality_special_attention_cases
                        (id, report_id, flagged_reason, created_by_account_id)
                    VALUES (?, ?, ?, ?)
                    """, UUID.randomUUID(), reportId, reason, inspectorAccountId);
        }

        Map<String, Object> auditData = new LinkedHashMap<>();
        auditData.put("formType", submission.formType().name());
        auditData.put("jobCardReference", productionJob.jobCardNumber());
        auditData.put("observationCount", submission.observations().size());
        auditData.put("status", reportStatus);
        audit.record(inspectorAccountId, flagged ? "QUALITY_REPORT_FLAGGED" : "QUALITY_REPORT_SUBMITTED",
                "QUALITY_REPORT", reportId,
                flagged ? "Report submitted with failed observations" : "Quality inspection report submitted",
                null, auditData);

        return get(reportId);
    }

    @Transactional
    public QualitySecondaryInspectionView recordSecondaryInspection(
            UUID caseId, QualitySecondaryInspectionSubmission submission, UUID inspectorAccountId) {
        String status = caseStatus(caseId);
        if (!"OPEN".equals(status)) {
            throw new ConflictException("A secondary inspection can only be recorded for an open case.");
        }
        UUID inspectionId = UUID.randomUUID();
        Instant inspectedAt = Instant.now();
        String detailsJson;
        try {
            detailsJson = objectMapper.writeValueAsString(submission.reportDetails());
        } catch (JacksonException exception) {
            throw new IllegalArgumentException("Secondary inspection details are not valid JSON.");
        }
        jdbc.update("""
                INSERT INTO quality_secondary_inspections
                    (id, case_id, inspector_account_id, inspected_at, report_details,
                     inspector_decision, decision_reason)
                VALUES (?, ?, ?, ?, ?::jsonb, ?, ?)
                """, inspectionId, caseId, inspectorAccountId, Timestamp.from(inspectedAt),
                detailsJson, submission.inspectorDecision().name(), submission.decisionReason().trim());
        int updated = jdbc.update("""
                UPDATE quality_special_attention_cases
                SET status = 'SECONDARY_RECORDED', outcome_reason = NULL, closed_at = NULL,
                    updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ? AND status = 'OPEN'
                """, caseId);
        if (updated != 1) throw new ConflictException("The special-attention case changed during review.");
        audit.record(inspectorAccountId, "QUALITY_SECONDARY_INSPECTION_RECORDED",
                "QUALITY_SPECIAL_ATTENTION_CASE", caseId, submission.decisionReason(), null,
                Map.of("inspectionId", inspectionId.toString(),
                        "decision", submission.inspectorDecision().name()));
        return secondaryInspection(inspectionId);
    }

    @Transactional(readOnly = true)
    public QualitySecondaryInspectionView latestSecondaryInspection(UUID caseId) {
        caseStatus(caseId);
        List<UUID> ids = jdbc.query("""
                SELECT id FROM quality_secondary_inspections
                WHERE case_id = ?
                ORDER BY inspected_at DESC, created_at DESC
                LIMIT 1
                """, (rs, row) -> rs.getObject("id", UUID.class), caseId);
        if (ids.isEmpty()) throw new NotFoundException("Secondary inspection not found.");
        return secondaryInspection(ids.getFirst());
    }

    @Transactional
    public QualityAdminReviewView recordAdminReview(
            UUID caseId, QualityAdminReviewSubmission submission, UUID adminAccountId) {
        String previousStatus = caseStatus(caseId);
        boolean markUnattended = submission.action() == QualityAdminReviewAction.MARK_UNATTENDED;
        if (markUnattended) {
            if (!List.of("OPEN", "SECONDARY_RECORDED").contains(previousStatus)) {
                throw new ConflictException("Only an open or secondary-recorded case can be marked unattended.");
            }
            if (submission.secondaryInspectionId() != null) {
                Integer inspectionCount = jdbc.queryForObject("""
                        SELECT COUNT(*) FROM quality_secondary_inspections
                        WHERE id = ? AND case_id = ?
                        """, Integer.class, submission.secondaryInspectionId(), caseId);
                if (inspectionCount == null || inspectionCount == 0) {
                    throw new IllegalArgumentException("The secondary inspection does not belong to this case.");
                }
            }
        } else {
            if (!"SECONDARY_RECORDED".equals(previousStatus)) {
                throw new ConflictException("Admin review requires a recorded secondary inspection.");
            }
            if (submission.secondaryInspectionId() == null) {
                throw new IllegalArgumentException("A secondary inspection is required for this Admin decision.");
            }
            Integer inspectionCount = jdbc.queryForObject("""
                    SELECT COUNT(*) FROM quality_secondary_inspections
                    WHERE id = ? AND case_id = ?
                    """, Integer.class, submission.secondaryInspectionId(), caseId);
            if (inspectionCount == null || inspectionCount == 0) {
                throw new IllegalArgumentException("The secondary inspection does not belong to this case.");
            }
            String inspectorDecision = jdbc.queryForObject("""
                    SELECT inspector_decision FROM quality_secondary_inspections
                    WHERE id = ? AND case_id = ?
                    """, String.class, submission.secondaryInspectionId(), caseId);
            if (submission.action() == QualityAdminReviewAction.ACCEPT_PASS
                    && !"RECOMMEND_PASS".equals(inspectorDecision)) {
                throw new IllegalArgumentException("The Admin decision conflicts with the Inspector recommendation. Use an explicit override action.");
            }
            if (submission.action() == QualityAdminReviewAction.ACCEPT_FAIL
                    && !"RECOMMEND_FAIL".equals(inspectorDecision)) {
                throw new IllegalArgumentException("The Admin decision conflicts with the Inspector recommendation. Use an explicit override action.");
            }
        }

        String resultingStatus = switch (submission.action()) {
            case ACCEPT_PASS, OVERRIDE_PASS -> "PASSED";
            case ACCEPT_FAIL, OVERRIDE_FAIL -> "FAILED";
            case RETURN_FOR_REVIEW -> "OPEN";
            case MARK_UNATTENDED -> "UNATTENDED";
        };
        Instant reviewedAt = Instant.now();
        UUID reviewId = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO quality_admin_reviews
                    (id, case_id, admin_account_id, secondary_inspection_id, action,
                     reason, previous_status, resulting_status, reviewed_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, reviewId, caseId, adminAccountId, submission.secondaryInspectionId(),
                submission.action().name(), submission.reason().trim(), previousStatus,
                resultingStatus, Timestamp.from(reviewedAt));
        Timestamp closedAt = "OPEN".equals(resultingStatus) ? null : Timestamp.from(reviewedAt);
        int updated = jdbc.update("""
                UPDATE quality_special_attention_cases
                SET status = ?, outcome_reason = ?, closed_at = ?,
                    updated_at = CURRENT_TIMESTAMP, version = version + 1
                WHERE id = ? AND status = ?
                """, resultingStatus, submission.reason().trim(), closedAt, caseId, previousStatus);
        if (updated != 1) throw new ConflictException("The special-attention case changed during Admin review.");
        audit.record(adminAccountId, "QUALITY_ADMIN_REVIEW_RECORDED",
                "QUALITY_SPECIAL_ATTENTION_CASE", caseId, submission.reason(),
                Map.of("status", previousStatus),
                Map.of("status", resultingStatus, "action", submission.action().name()));
        return new QualityAdminReviewView(reviewId, caseId, adminAccountId,
                submission.secondaryInspectionId(), submission.action().name(),
                submission.reason().trim(), previousStatus, resultingStatus, reviewedAt);
    }

    private String caseStatus(UUID caseId) {
        List<String> statuses = jdbc.query(
                "SELECT status FROM quality_special_attention_cases WHERE id = ?",
                (rs, row) -> rs.getString("status"), caseId);
        if (statuses.isEmpty()) throw new NotFoundException("Special-attention case not found.");
        return statuses.getFirst();
    }

    private QualitySecondaryInspectionView secondaryInspection(UUID inspectionId) {
        return jdbc.query("""
                SELECT id, case_id, inspector_account_id, inspected_at, report_details,
                       inspector_decision, decision_reason
                FROM quality_secondary_inspections WHERE id = ?
                """, (rs, row) -> {
            Map<String, Object> details;
            try {
                details = objectMapper.readValue(rs.getString("report_details"), new TypeReference<>() {});
            } catch (JacksonException exception) {
                throw new IllegalStateException("Stored secondary inspection details could not be read.", exception);
            }
            return new QualitySecondaryInspectionView(
                    rs.getObject("id", UUID.class), rs.getObject("case_id", UUID.class),
                    rs.getObject("inspector_account_id", UUID.class),
                    rs.getTimestamp("inspected_at").toInstant(), details,
                    rs.getString("inspector_decision"), rs.getString("decision_reason"));
        }, inspectionId).stream().findFirst()
                .orElseThrow(() -> new NotFoundException("Secondary inspection not found."));
    }

    @Transactional(readOnly = true)
    public QualitySpecialAttentionMonthlySummary monthlySpecialAttention(int year, int month) {
        if (year < 2000 || year > 2200 || month < 1 || month > 12) {
            throw new IllegalArgumentException("A valid year and month are required.");
        }
        LocalDate firstDay = LocalDate.of(year, month, 1);
        Timestamp monthStart = Timestamp.from(firstDay.atStartOfDay(FactoryBusinessDate.ZONE).toInstant());
        Timestamp nextMonthStart = Timestamp.from(firstDay.plusMonths(1)
                .atStartOfDay(FactoryBusinessDate.ZONE).toInstant());
        return jdbc.queryForObject("""
                SELECT COUNT(*) AS total,
                       COUNT(*) FILTER (WHERE status = 'OPEN') AS open,
                       COUNT(*) FILTER (WHERE status = 'SECONDARY_RECORDED') AS secondary_recorded,
                       COUNT(*) FILTER (WHERE status = 'PASSED') AS passed,
                       COUNT(*) FILTER (WHERE status = 'FAILED') AS failed,
                       COUNT(*) FILTER (WHERE status = 'UNATTENDED') AS unattended
                FROM quality_special_attention_cases
                WHERE flagged_at >= ? AND flagged_at < ?
                """, (rs, row) -> new QualitySpecialAttentionMonthlySummary(
                year, month, rs.getLong("total"), rs.getLong("open"),
                rs.getLong("secondary_recorded"), rs.getLong("passed"),
                rs.getLong("failed"), rs.getLong("unattended")),
                monthStart, nextMonthStart);
    }

    @Transactional(readOnly = true)
    public List<QualitySpecialAttentionView> listSpecialAttention(String status) {
        String sql = """
                SELECT c.id AS case_id, r.id AS report_id, r.job_card_reference,
                       r.report_date, r.form_type, c.flagged_at, c.flagged_reason,
                       c.affected_quantity, c.status, c.outcome_reason
                FROM quality_special_attention_cases c
                JOIN quality_reports r ON r.id = c.report_id
                """;
        if (status == null || status.isBlank()) {
            return jdbc.query(sql + " ORDER BY c.flagged_at DESC", (rs, row) -> {
                BigDecimal affectedQuantity = rs.getBigDecimal("affected_quantity");
                return new QualitySpecialAttentionView(
                        rs.getObject("case_id", UUID.class),
                        rs.getObject("report_id", UUID.class),
                        rs.getString("job_card_reference"),
                        rs.getDate("report_date").toLocalDate(),
                        rs.getString("form_type"),
                        rs.getTimestamp("flagged_at").toInstant(),
                        rs.getString("flagged_reason"),
                        affectedQuantity,
                        affectedQuantity == null ? "WHOLE_JOB_CARD" : "AFFECTED_QUANTITY",
                        rs.getString("status"),
                        rs.getString("outcome_reason"));
            });
        }
        if (!List.of("OPEN", "SECONDARY_RECORDED", "PASSED", "FAILED", "UNATTENDED").contains(status)) {
            throw new IllegalArgumentException("Unsupported special-attention status.");
        }
        return jdbc.query(sql + " WHERE c.status = ? ORDER BY c.flagged_at DESC", (rs, row) -> {
            BigDecimal affectedQuantity = rs.getBigDecimal("affected_quantity");
            return new QualitySpecialAttentionView(
                    rs.getObject("case_id", UUID.class),
                    rs.getObject("report_id", UUID.class),
                    rs.getString("job_card_reference"),
                    rs.getDate("report_date").toLocalDate(),
                    rs.getString("form_type"),
                    rs.getTimestamp("flagged_at").toInstant(),
                    rs.getString("flagged_reason"),
                    affectedQuantity,
                    affectedQuantity == null ? "WHOLE_JOB_CARD" : "AFFECTED_QUANTITY",
                    rs.getString("status"),
                    rs.getString("outcome_reason"));
        }, status);
    }

    @Transactional(readOnly = true)
    public List<QualityReportView> list(LocalDate reportDate, String status, String jobCardReference) {
        StringBuilder sql = new StringBuilder("SELECT id FROM quality_reports WHERE 1 = 1");
        List<Object> arguments = new ArrayList<>();
        if (reportDate != null) {
            sql.append(" AND report_date = ?");
            arguments.add(reportDate);
        }
        if (status != null && !status.isBlank()) {
            if (!List.of("DRAFT", "SUBMITTED", "FLAGGED", "WITHDRAWN").contains(status)) {
                throw new IllegalArgumentException("Unsupported Quality report status.");
            }
            sql.append(" AND status = ?");
            arguments.add(status);
        }
        if (jobCardReference != null && !jobCardReference.isBlank()) {
            sql.append(" AND job_card_reference ILIKE ?");
            arguments.add("%" + jobCardReference.trim() + "%");
        }
        sql.append(" ORDER BY report_date DESC, created_at DESC");
        List<UUID> ids = jdbc.query(sql.toString(),
                (rs, row) -> rs.getObject("id", UUID.class), arguments.toArray());
        return ids.stream().map(this::get).toList();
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
                        remarksFromHeaderData(rs.getString("header_data")),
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
                report.shiftLabel(), report.reportTime(), report.remarks(), report.inspectorAccountId(),
                report.status(), report.submittedAt(), observations);
    }

    private String headerDataJson(String remarks) {
        Map<String, Object> data = new LinkedHashMap<>();
        if (remarks != null && !remarks.isBlank()) data.put("remarks", remarks.trim());
        try {
            return objectMapper.writeValueAsString(data);
        } catch (JacksonException exception) {
            throw new IllegalArgumentException("Quality report remarks are not valid JSON.");
        }
    }

    private String remarksFromHeaderData(String json) {
        try {
            Map<String, Object> data = objectMapper.readValue(
                    json, new TypeReference<LinkedHashMap<String, Object>>() {});
            Object value = data.get("remarks");
            return value == null ? null : value.toString();
        } catch (JacksonException exception) {
            throw new IllegalStateException("Stored Quality report header data is invalid.");
        }
    }

    private static String trimToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    private static String emptyToNull(String value) {
        return value == null || value.isBlank() ? null : value;
    }
}
