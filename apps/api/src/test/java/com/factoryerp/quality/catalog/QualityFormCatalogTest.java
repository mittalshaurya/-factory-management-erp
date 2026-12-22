package com.factoryerp.quality.catalog;

import org.junit.jupiter.api.Test;

import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

class QualityFormCatalogTest {

    @Test
    void exposesEightDistinctFactoryFormTypes() {
        Map<QualityFormType, QualityFormDefinition> forms = QualityFormCatalog.all().stream()
                .collect(Collectors.toMap(QualityFormDefinition::type, Function.identity()));

        assertEquals(8, forms.size());
        assertEquals(Set.of(
                QualityFormType.BOARD_LINE_INSPECTION,
                QualityFormType.JALI_INSPECTION,
                QualityFormType.PRINTING_FOLDER_GLUER_INSPECTION,
                QualityFormType.FOLDER_GLUER_INSPECTION,
                QualityFormType.GLUE_INSPECTION,
                QualityFormType.INSTRUMENT_CALIBRATION,
                QualityFormType.PRE_DISPATCH_INSPECTION,
                QualityFormType.INCOMING_KRAFT_PAPER_INSPECTION
        ), forms.keySet());
    }

    @Test
    void newlySuppliedFormsKeepTheirOwnDedicatedStructures() {
        QualityFormDefinition pdi = QualityFormCatalog.get(QualityFormType.PRE_DISPATCH_INSPECTION);
        QualityFormDefinition kraft = QualityFormCatalog.get(QualityFormType.INCOMING_KRAFT_PAPER_INSPECTION);
        assertFalse(pdi.jobCardRequired());
        assertEquals(0, pdi.observationSlots());
        Set<String> pdiDefectRows = pdi.parameters().stream()
                .map(QualityFieldDefinition::code).collect(Collectors.toSet());
        assertTrue(pdiDefectRows.containsAll(Set.of(
                "critical_source_wording_unclear_count", "critical_low_bursting_strength_count", "critical_dimension_variation_count",
                "critical_delamination_count", "major_overlapping_flaps_count",
                "major_off_register_die_cutting_count", "major_mixed_boxes_count",
                "major_improper_creasing_count", "major_less_flute_height_count",
                "major_partition_plate_dimension_deviation_count", "minor_off_centered_printing_count",
                "minor_colour_or_shade_variation_count", "minor_transit_scuffing_count",
                "minor_dirty_boxes_count"
        )));
        assertFalse(kraft.jobCardRequired());
        assertEquals(0, kraft.observationSlots());
        assertFalse(kraft.timeSeries());
        assertTrue(kraft.repeatingRows());
        assertTrue(kraft.parameters().stream().anyMatch(p -> p.code().equals("reel_number")));
        assertTrue(kraft.parameters().stream().anyMatch(p -> p.code().equals("ash_percentage")));
    }

    @Test
    void productionInspectionFormsRetainFiveIndependentObservations() {
        for (QualityFormType type : Set.of(
                QualityFormType.BOARD_LINE_INSPECTION,
                QualityFormType.JALI_INSPECTION,
                QualityFormType.PRINTING_FOLDER_GLUER_INSPECTION,
                QualityFormType.FOLDER_GLUER_INSPECTION
        )) {
            QualityFormDefinition form = QualityFormCatalog.get(type);
            assertEquals(5, form.observationSlots(), type.name());
            assertTrue(form.jobCardRequired(), type.name());
        }
    }

    @Test
    void glueInspectionAndCalibrationKeepTheirOwnNonSamplingStructures() {
        QualityFormDefinition glue = QualityFormCatalog.get(QualityFormType.GLUE_INSPECTION);
        QualityFormDefinition calibration = QualityFormCatalog.get(QualityFormType.INSTRUMENT_CALIBRATION);

        assertEquals(0, glue.observationSlots());
        assertEquals(0, calibration.observationSlots());
        assertTrue(glue.timeSeries());
        assertFalse(calibration.jobCardRequired());
        assertTrue(glue.parameters().stream().anyMatch(p -> p.code().equals("caustic_source_label")
                && p.label().equals("CASTIC")));
        assertTrue(glue.parameters().stream().anyMatch(p -> p.code().equals("borax_source_label")
                && p.label().equals("BOREX")));
        assertTrue(calibration.parameters().stream().anyMatch(p -> p.code().equals("certificate_number")));
    }

    @Test
    void keepsRequiredAndObservedDimensionsSeparateOnFolderGluerForm() {
        QualityFormDefinition form = QualityFormCatalog.get(QualityFormType.FOLDER_GLUER_INSPECTION);
        Set<String> codes = form.parameters().stream().map(QualityFieldDefinition::code).collect(Collectors.toSet());

        assertTrue(codes.containsAll(Set.of(
                "required_length", "observed_length",
                "required_width", "observed_width",
                "required_height", "observed_height"
        )));
    }

    @Test
    void allFieldCodesAreUniqueWithinEachFormAndSourceSpecificationsArePreserved() {
        for (QualityFormDefinition form : QualityFormCatalog.all()) {
            Set<String> codes = new HashSet<>();
            form.headerFields().forEach(field -> assertTrue(codes.add(field.code()),
                    () -> form.type() + " duplicate header code " + field.code()));
            form.parameters().forEach(field -> assertTrue(codes.add(field.code()),
                    () -> form.type() + " duplicate parameter code " + field.code()));
        }

        assertEquals("95° C ± 10", QualityFormCatalog.get(QualityFormType.BOARD_LINE_INSPECTION)
                .parameters().stream().filter(p -> p.code().equals("cb_flute_temperature"))
                .findFirst().orElseThrow().sourceSpecification());
        assertEquals("AS PER STD.; 8.0 (±2%)", QualityFormCatalog.get(QualityFormType.JALI_INSPECTION)
                .parameters().stream().filter(p -> p.code().equals("board_moisture"))
                .findFirst().orElseThrow().sourceSpecification());
    }
}
