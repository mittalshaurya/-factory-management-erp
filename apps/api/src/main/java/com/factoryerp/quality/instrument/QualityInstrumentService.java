package com.factoryerp.quality.instrument;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class QualityInstrumentService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;

    public QualityInstrumentService(JdbcTemplate jdbc, AuditService audit) {
        this.jdbc = jdbc;
        this.audit = audit;
    }

    @Transactional
    public QualityInstrumentView create(QualityInstrumentSubmission submission, UUID actorId) {
        UUID id = UUID.randomUUID();
        String name = submission.instrumentName().trim();
        jdbc.update("""
                INSERT INTO quality_instruments (id, instrument_name, manufacturer, instrument_location)
                VALUES (?, ?, ?, ?)
                """, id, name, trimToNull(submission.manufacturer()), trimToNull(submission.instrumentLocation()));
        audit.record(actorId, "QUALITY_INSTRUMENT_CREATED", "QUALITY_INSTRUMENT", id,
                "Quality instrument registered", null, Map.of("instrumentName", name));
        return get(id);
    }

    @Transactional
    public CalibrationView addCalibration(UUID instrumentId, CalibrationSubmission submission, UUID actorId) {
        ensureInstrumentExists(instrumentId);
        if (submission.dueDate().isBefore(submission.calibrationDate())) {
            throw new IllegalArgumentException("Calibration due date cannot be before the calibration date.");
        }
        if (submission.reviewDate() != null && submission.reviewDate().isBefore(submission.calibrationDate())) {
            throw new IllegalArgumentException("Review date cannot be before the calibration date.");
        }
        UUID calibrationId = UUID.randomUUID();
        UUID reviewer = submission.reviewDate() == null ? null : actorId;
        jdbc.update("""
                INSERT INTO instrument_calibrations
                    (id, instrument_id, certificate_number, calibration_date, due_date,
                     review_date, reviewed_by_account_id)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """, calibrationId, instrumentId, submission.certificateNumber().trim(),
                submission.calibrationDate(), submission.dueDate(), submission.reviewDate(), reviewer);
        audit.record(actorId, "QUALITY_CALIBRATION_RECORDED", "INSTRUMENT_CALIBRATION",
                calibrationId, "Instrument calibration record added", null,
                Map.of("instrumentId", instrumentId.toString(),
                        "certificateNumber", submission.certificateNumber().trim()));
        return calibration(instrumentId, calibrationId);
    }

    @Transactional(readOnly = true)
    public List<QualityInstrumentView> list() {
        List<UUID> ids = jdbc.query("SELECT id FROM quality_instruments WHERE active = TRUE ORDER BY instrument_name, id",
                (rs, row) -> rs.getObject("id", UUID.class));
        return ids.stream().map(this::get).toList();
    }

    @Transactional(readOnly = true)
    public QualityInstrumentView get(UUID instrumentId) {
        List<QualityInstrumentView> rows = jdbc.query("""
                SELECT id, instrument_name, manufacturer, instrument_location, active, created_at
                FROM quality_instruments WHERE id = ?
                """, (rs, row) -> new QualityInstrumentView(
                rs.getObject("id", UUID.class),
                rs.getString("instrument_name"),
                rs.getString("manufacturer"),
                rs.getString("instrument_location"),
                rs.getBoolean("active"),
                rs.getTimestamp("created_at").toInstant(),
                List.of()), instrumentId);
        if (rows.isEmpty()) throw new NotFoundException("Quality instrument not found.");
        List<CalibrationView> calibrations = jdbc.query("""
                SELECT c.id, c.certificate_number, c.calibration_date, c.due_date, c.review_date,
                       c.reviewed_by_account_id, a.username AS reviewed_by_username, c.created_at
                FROM instrument_calibrations c
                LEFT JOIN user_accounts a ON a.id = c.reviewed_by_account_id
                WHERE c.instrument_id = ?
                ORDER BY c.calibration_date DESC, c.created_at DESC
                """, (rs, row) -> new CalibrationView(
                rs.getObject("id", UUID.class),
                rs.getString("certificate_number"),
                rs.getDate("calibration_date").toLocalDate(),
                rs.getDate("due_date").toLocalDate(),
                rs.getDate("review_date") == null ? null : rs.getDate("review_date").toLocalDate(),
                rs.getObject("reviewed_by_account_id", UUID.class),
                rs.getString("reviewed_by_username"),
                rs.getTimestamp("created_at").toInstant()), instrumentId);
        QualityInstrumentView instrument = rows.getFirst();
        return new QualityInstrumentView(instrument.id(), instrument.instrumentName(),
                instrument.manufacturer(), instrument.instrumentLocation(), instrument.active(),
                instrument.createdAt(), calibrations);
    }

    private CalibrationView calibration(UUID instrumentId, UUID calibrationId) {
        return get(instrumentId).calibrations().stream()
                .filter(item -> item.id().equals(calibrationId))
                .findFirst()
                .orElseThrow(() -> new NotFoundException("Calibration record not found."));
    }

    private void ensureInstrumentExists(UUID instrumentId) {
        Integer count = jdbc.queryForObject(
                "SELECT COUNT(*) FROM quality_instruments WHERE id = ?", Integer.class, instrumentId);
        if (count == null || count == 0) throw new NotFoundException("Quality instrument not found.");
    }

    private static String trimToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
