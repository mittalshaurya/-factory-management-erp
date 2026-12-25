package com.factoryerp.quality.sourceforms;

import com.factoryerp.integration.quality.QualityPdiDispatchLookup;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/**
 * Quality-owned PDI adapter. Dispatch consumes the submitted PDI decision;
 * unclassified failures are blocked rather than assigned an invented severity.
 */
@Service
public class QualityPdiDispatchLookupAdapter implements QualityPdiDispatchLookup {
    private static final Set<String> BOX_CHECKS = Set.of(
            "damaged_boxes", "mixed_dirty_boxes", "bird_dropping_contamination", "wet_boxes");
    private static final Set<String> VEHICLE_CHECKS = Set.of(
            "truck_cleanliness", "truck_condition", "truck_dryness", "vehicle_suitability",
            "box_height", "tarpaulin_condition", "ropes_strapping_condition", "rope_length");

    private final QualitySourceFormService forms;

    public QualityPdiDispatchLookupAdapter(QualitySourceFormService forms) {
        this.forms = forms;
    }

    @Override
    @Transactional(readOnly = true)
    public DispatchPdiSnapshot getDispatchPdi(UUID reportId) {
        QualityPdiView report = forms.getPdi(reportId);
        if (report.dispatchDate() == null || report.truckNumber() == null || report.truckNumber().isBlank()) {
            throw new IllegalStateException("Dispatch PDI must identify its inspection date and truck number.");
        }
        validateCompleteChecks(report.boxChecks(), BOX_CHECKS, "box");
        validateCompleteChecks(report.vehicleChecks(), VEHICLE_CHECKS, "vehicle");

        long critical = count(report.defectCounts(), "critical");
        long major = count(report.defectCounts(), "major");
        long minor = count(report.defectCounts(), "minor");
        if (major > 0) {
            throw new IllegalStateException("PDI contains Major defects; Dispatch has no approved Major-to-severity mapping, so loading remains blocked.");
        }

        boolean boxFailed = hasFailure(report.boxChecks()) || critical > 0 || minor > 0;
        String boxResult = boxFailed ? "FAILED" : "PASSED";
        String boxSeverity = critical > 0 ? "CRITICAL" : minor > 0 ? "MINOR" : "NONE";
        if (boxFailed && "NONE".equals(boxSeverity)) {
            throw new IllegalStateException("PDI box checks failed without an approved Critical or Minor defect classification.");
        }

        if (hasFailure(report.vehicleChecks())) {
            throw new IllegalStateException("PDI vehicle checks contain a failure without an approved vehicle-failure severity; loading remains blocked.");
        }
        return new DispatchPdiSnapshot(report.id(), boxResult, boxSeverity,
                "PASSED", "NONE", report.dispatchDate(), report.truckNumber());
    }

    private static void validateCompleteChecks(Map<String, Object> checks, Set<String> required, String label) {
        if (checks == null || !checks.keySet().containsAll(required)) {
            throw new IllegalStateException("PDI must explicitly assess every " + label + " checklist item before Dispatch clearance.");
        }
        for (String key : required) {
            Object value = checks.get(key);
            if (!"PASS".equalsIgnoreCase(String.valueOf(value)) && !"FAIL".equalsIgnoreCase(String.valueOf(value))) {
                throw new IllegalStateException("PDI " + label + " checklist contains NOT_ASSESSED or an invalid value; Dispatch clearance is blocked.");
            }
        }
    }

    private static boolean hasFailure(Map<String, Object> checks) {
        return checks.values().stream().anyMatch(value -> "FAIL".equalsIgnoreCase(String.valueOf(value)));
    }

    private static long count(Map<String, Object> counts, String category) {
        if (counts == null) return 0;
        Object value = counts.get(category);
        if (value instanceof Number number) return number.longValue();
        if (value instanceof Map<?, ?> rows) {
            return rows.values().stream().filter(Number.class::isInstance)
                    .map(Number.class::cast).mapToLong(Number::longValue).sum();
        }
        return 0;
    }
}
