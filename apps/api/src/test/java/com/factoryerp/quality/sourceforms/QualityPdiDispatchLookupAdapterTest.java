package com.factoryerp.quality.sourceforms;

import com.factoryerp.integration.quality.QualityPdiDispatchLookup.DispatchPdiSnapshot;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class QualityPdiDispatchLookupAdapterTest {
    private static final UUID REPORT_ID = UUID.randomUUID();

    @Test
    void completePassingPdiProducesTwoPassingDispatchGates() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(boxChecks("PASS"), vehicleChecks("PASS"), zeroDefects(), "UP-01"));
        DispatchPdiSnapshot snapshot = new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID);

        assertEquals("PASSED", snapshot.boxResult());
        assertEquals("NONE", snapshot.boxSeverity());
        assertEquals("PASSED", snapshot.vehicleResult());
        assertEquals("NONE", snapshot.vehicleSeverity());
        assertEquals("UP-01", snapshot.truckNumber());
    }

    @Test
    void minorBoxDefectsRequireMinorDispatchOverride() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(boxChecks("PASS"), vehicleChecks("PASS"),
                Map.<String, Object>of("critical", 0, "major", 0, "minor", 2), "UP-01"));

        DispatchPdiSnapshot snapshot = new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID);
        assertEquals("FAILED", snapshot.boxResult());
        assertEquals("MINOR", snapshot.boxSeverity());
    }

    @Test
    void criticalBoxDefectsRemainCriticalAndCannotBeOverriddenByDispatchPolicy() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(boxChecks("PASS"), vehicleChecks("PASS"),
                Map.<String, Object>of("critical", 1, "major", 0, "minor", 0), "UP-01"));

        DispatchPdiSnapshot snapshot = new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID);
        assertEquals("FAILED", snapshot.boxResult());
        assertEquals("CRITICAL", snapshot.boxSeverity());
    }

    @Test
    void majorDefectsAreBlockedUntilSeverityMappingIsApproved() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(boxChecks("PASS"), vehicleChecks("PASS"),
                Map.<String, Object>of("critical", 0, "major", 1, "minor", 0), "UP-01"));

        assertThrows(IllegalStateException.class,
                () -> new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID));
    }

    @Test
    void incompleteOrUnassessedChecklistsAreBlocked() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(
                Map.<String, Object>of("damaged_boxes", "PASS"),
                vehicleChecks("PASS"), zeroDefects(), "UP-01"));

        assertThrows(IllegalStateException.class,
                () -> new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID));
    }

    @Test
    void failedVehicleChecksAreBlockedWithoutInventingSeverity() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(
                boxChecks("PASS"), vehicleChecks("FAIL"), zeroDefects(), "UP-01"));

        assertThrows(IllegalStateException.class,
                () -> new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID));
    }

    @Test
    void pdiMustIdentifyItsTruckAndInspectionDate() {
        QualitySourceFormService forms = mock(QualitySourceFormService.class);
        when(forms.getPdi(REPORT_ID)).thenReturn(report(boxChecks("PASS"), vehicleChecks("PASS"),
                zeroDefects(), " "));

        assertThrows(IllegalStateException.class,
                () -> new QualityPdiDispatchLookupAdapter(forms).getDispatchPdi(REPORT_ID));
    }

    private static QualityPdiView report(Map<String, Object> boxes, Map<String, Object> vehicle,
            Map<String, Object> defects, String truck) {
        return new QualityPdiView(REPORT_ID, "Customer", "Product", LocalDate.of(2026, 12, 24),
                LocalDate.of(2026, 12, 25), "INV-01", truck, "quality-inspector",
                boxes, vehicle, defects, UUID.randomUUID(), Instant.parse("2026-12-25T06:00:00Z"));
    }

    private static Map<String, Object> boxChecks(String value) {
        return Map.of("damaged_boxes", value, "mixed_dirty_boxes", value,
                "bird_dropping_contamination", value, "wet_boxes", value);
    }

    private static Map<String, Object> vehicleChecks(String value) {
        return Map.of("truck_cleanliness", value, "truck_condition", value, "truck_dryness", value,
                "vehicle_suitability", value, "box_height", value, "tarpaulin_condition", value,
                "ropes_strapping_condition", value, "rope_length", value);
    }

    private static Map<String, Object> zeroDefects() {
        return Map.of("critical", 0, "major", 0, "minor", 0);
    }
}
