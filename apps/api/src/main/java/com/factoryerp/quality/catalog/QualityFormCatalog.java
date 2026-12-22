package com.factoryerp.quality.catalog;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Version-one catalogue transcribed from the factory's supplied Quality
 * workbooks and source-form images. Its metadata is persisted by the approved Quality V2 schema.
 * It does not decide tolerance pass/fail outcomes.
 */
public final class QualityFormCatalog {
    private static final List<QualityFormDefinition> FORMS = List.of(
            new QualityFormDefinition(
                    QualityFormType.BOARD_LINE_INSPECTION,
                    "Board Line Inspection Report",
                    5, false, true,
                    fields("date|Date", "job_card_no|Job Card No.", "inspector_name|Inspector Name",
                            "time|Time", "shift|Shift", "batch_no|Batch No.", "job_name|Job Name"),
                    List.of(
                            f("cb_flute_temperature", "Temperature, C/B flute", "95° C ± 10", ""),
                            f("pre_heater_1_temperature", "Temperature at pre-heating 1", "75° C ± 10", ""),
                            f("pre_heater_2_temperature", "Temperature at pre-heating 2", "80° C ± 10", ""),
                            f("hot_plate_temperature", "Temperature at hot plate", "120° C ± 10", ""),
                            f("boiler_pressure_boiler", "Boiler pressure at boiler", "9 KG", ""),
                            f("boiler_pressure_fluting", "Boiler pressure at fluting", "7 KG", ""),
                            f("board_size", "Size of board (L × W × H)"),
                            f("reel_size", "Reel size"),
                            f("cutting_size", "Cutting size"),
                            f("flap_size", "Flap size"),
                            f("cb_flute", "C/B flute"),
                            f("board_thickness", "Board thickness"),
                            f("moisture", "Moisture", "8% (±2)", ""),
                            f("paper_combination", "Paper combination"),
                            f("pasting_defects", "Pasting defects, if any", "VISUAL", "Visual"),
                            f("viscosity", "Viscosity"),
                            f("sheet_weight", "Sheet weight"),
                            f("gsm", "GSM"),
                            f("bs", "BS")
                    )
            ),
            new QualityFormDefinition(
                    QualityFormType.JALI_INSPECTION,
                    "Jali Inspection Report",
                    5, false, true,
                    fields("date|Date", "job_card_no|Job Card No.", "shift|Shift",
                            "time|Time", "inspector_name|Inspector Name", "job_name|Job Name"),
                    List.of(
                            f("required_length", "Required length", "±3 mm", "Measuring tape"),
                            f("required_width", "Required width", "±3 mm", "Measuring tape"),
                            f("required_height", "Required height", "±3 mm", "Measuring tape"),
                            f("jali_thickness", "Jali thickness", "C/B, 3/5 ply; ±1", "Gauge meter"),
                            f("board_moisture", "Board moisture", "AS PER STD.; 8.0 (±2%)", "Moisture meter"),
                            f("jali_weight", "Jali weight", "AS PER REQ.", "Weight machine"),
                            f("jali_bs", "Jali BS", "AS PER REQ.", "BS machine"),
                            f("paper_combination", "Paper combination", "AS PER REQ.", "Visual"),
                            f("proper_creasing", "Proper creasing", "AS PER STD.", "Visual"),
                            f("delamination", "Delamination", "AS PER STD.", "Visual"),
                            f("bubbles", "Bubbles", "AS PER STD.", "Visual"),
                            f("line_out", "Line out", "AS PER STD.", "Visual"),
                            f("board_cutting", "Board cutting", "AS PER STD.", "Visual"),
                            f("artwork", "Art work", "AS PER STD.", "Visual")
                    )
            ),
            new QualityFormDefinition(
                    QualityFormType.PRINTING_FOLDER_GLUER_INSPECTION,
                    "Printing & Folder Gluer Inspection Report",
                    5, false, true,
                    fields("date|Date", "job_card_no|Job Card No.", "shift|Shift", "time|Time",
                            "inspector_name|Inspector Name", "batch_no|Batch No.", "job_name|Job Name"),
                    List.of(
                            f("required_length", "Required length", "±3 mm", "Measuring tape"),
                            f("required_width", "Required width", "±3 mm", "Measuring tape"),
                            f("required_height", "Required height", "±3 mm", "Measuring tape"),
                            f("printing_thickness", "Printing thickness", "C/B, 3/5 ply; ±1", "Gauge meter"),
                            f("board_moisture", "Board moisture", "AS PER STD.; 8.0 (±2%)", "Moisture meter"),
                            f("box_weight", "Box weight", "AS PER REQ.", "Weight machine"),
                            f("box_bs", "Box BS", "AS PER REQ.", "BS machine"),
                            f("box_colour", "Box colour", "AS PER REQ.", "Visual"),
                            f("colour_batch_number", "Colour batch number", "AS PER STD.", "Visual"),
                            f("colour_viscosity", "Colour viscosity", "AS PER STD.", "Viscosity cup"),
                            f("glue_viscosity", "Glue viscosity", "AS PER STD.", "Viscosity cup"),
                            f("proper_creasing", "Proper creasing", "AS PER STD.", "Visual"),
                            f("delamination", "Delamination", "AS PER STD.", "Visual"),
                            f("bubbles", "Bubbles", "AS PER STD.", "Visual"),
                            f("line_out", "Line out", "AS PER STD.", "Visual"),
                            f("board_cutting", "Board cutting", "AS PER STD.", "Visual"),
                            f("artwork", "Art work", "AS PER STD.", "Visual"),
                            f("miss_print", "Miss print", "AS PER STD.", "Visual")
                    )
            ),
            new QualityFormDefinition(
                    QualityFormType.FOLDER_GLUER_INSPECTION,
                    "Folder Gluer Inspection Report",
                    5, false, true,
                    fields("date|Date", "job_card_no|Job Card No.", "shift|Shift", "time|Time",
                            "inspector_name|Inspector Name", "batch_no|Batch No.", "job_name|Job Name"),
                    List.of(
                            f("required_length", "Required length", "±3 mm", "Measuring tape"),
                            f("observed_length", "Observed length"),
                            f("required_width", "Required width", "±3 mm", "Measuring tape"),
                            f("observed_width", "Observed width"),
                            f("required_height", "Required height", "±3 mm", "Measuring tape"),
                            f("observed_height", "Observed height"),
                            f("printing_thickness", "Printing thickness", "C/B, 3/5 ply; 3 (±1)", "Gauge meter"),
                            f("board_moisture", "Board moisture", "AS PER STD.; 8.0 (±2%)", "Moisture meter"),
                            f("box_weight", "Box weight", "AS PER REQ.; AS PER SPECS", "Weight machine"),
                            f("box_bs", "Box BS", "AS PER REQ.; AS PER SPECS", "BS machine"),
                            f("box_colour", "Box colour", "AS PER REQ.; AS PER SPECS", "Visual"),
                            f("colour_batch_number", "Colour batch number", "AS PER STD.", "Visual"),
                            f("colour_viscosity", "Colour viscosity", "AS PER STD.", "Visual"),
                            f("proper_creasing", "Proper creasing", "AS PER STD.", "Visual"),
                            f("delamination", "Delamination", "AS PER STD.", "Visual"),
                            f("bubbles", "Bubbles", "AS PER STD.", "Visual"),
                            f("line_out", "Line out", "AS PER STD.", "Visual"),
                            f("board_cutting", "Board cutting", "AS PER STD.", "Visual"),
                            f("artwork", "Art work", "AS PER STD.", "Visual"),
                            f("miss_print", "Miss print", "AS PER STD.", "Visual")
                    )
            ),
            new QualityFormDefinition(
                    QualityFormType.GLUE_INSPECTION,
                    "Glue Inspection Report",
                    0, true, false,
                    fields("date|Date", "prepared_by|Prepared By", "authorised_by|Auth. By"),
                    List.of(
                            f("serial_number", "SR. No."),
                            f("starch", "Starch"),
                            f("caustic_source_label", "CASTIC"),
                            f("borax_source_label", "BOREX"),
                            f("water", "Water"),
                            f("time", "Time"),
                            f("tank_viscosity", "Tank Viscosity"),
                            f("gel_point_source_label", "JEL POINT"),
                            f("tank_temperature", "Tank Temperature"),
                            f("corrugation_viscosity", "Corrugation Viscosity"),
                            f("panel_temperature", "Panel Temperature"),
                            f("item_name", "Item Name"),
                            f("production", "Production")
                    )
            ),
            new QualityFormDefinition(
                    QualityFormType.INSTRUMENT_CALIBRATION,
                    "Instrument Calibration Register",
                    0, false, false,
                    fields("instrument_name|Name of Instrument", "manufacturer|Manufactured By",
                            "location|Location of Instrument"),
                    fields("certificate_number|Certificate No.", "calibration_date|Date of Calibration",
                            "due_date|Due Date of Calibration", "review_date|Date of Review",
                            "reviewed_by|Review By")
            ),
            new QualityFormDefinition(
                    QualityFormType.PRE_DISPATCH_INSPECTION,
                    "Pre-Dispatch Inspection Report (PDI)",
                    0, false, false,
                    fields("customer_name|ग्राहक का नाम", "product_name|उत्पाद का नाम",
                            "production_date|उत्पादन की तिथि", "dispatch_date|डिस्पैच की तिथि",
                            "invoice_number|इनवॉइस नं.", "truck_number|ट्रक नं."),
                    fields("box_checks|डिब्बों की गुणवत्ता जाँच",
                            "vehicle_checks|ट्रक की गुणवत्ता जाँच",
                            "critical_printing_defect_count|Critical — printing defect count (source wording unclear)",
                            "critical_low_bursting_strength_count|Critical — low bursting strength count",
                            "critical_dimension_variation_count|Critical — dimension variation count",
                            "critical_delamination_count|Critical — delamination count",
                            "major_overlapping_flaps_count|Major — overlapping flaps count",
                            "major_off_register_die_cutting_count|Major — off-register die cutting count",
                            "major_mixed_boxes_count|Major — mixed boxes count",
                            "major_improper_creasing_count|Major — improper creasing count",
                            "major_less_flute_height_count|Major — less flute height count",
                            "major_partition_plate_dimension_deviation_count|Major — partition/plate dimension deviation count",
                            "minor_off_centered_printing_count|Minor — off-centred printing count",
                            "minor_colour_or_shade_variation_count|Minor — colour/shade variation count",
                            "minor_transit_scuffing_count|Minor — transit scuffing count",
                            "minor_dirty_boxes_count|Minor — dirty boxes count")
            ),
            new QualityFormDefinition(
                    QualityFormType.INCOMING_KRAFT_PAPER_INSPECTION,
                    "Quality Report of Incoming Kraft Paper",
                    0, false, true, false,
                    fields("mill_name|Mill Name", "invoice_packing_slip|Invoice/Packing Slip",
                            "received_date|Recvd. Date", "mentioned_gsm|Mentioned GSM",
                            "mentioned_bf|Mentioned BF"),
                    fields("reel_number|Reel No.", "size_inch|Size (Inch)",
                            "weight_kg|Weight (K.G.)", "actual_gsm|Actual GSM",
                            "actual_bf|Actual B.F.", "average_gsm|Average GSM",
                            "cobb_value|Cobb", "rct_value|R.C.T.", "ash_percentage|Ash Percentage")
            )
    );

    private static final Map<QualityFormType, QualityFormDefinition> BY_TYPE = FORMS.stream()
            .collect(Collectors.toUnmodifiableMap(QualityFormDefinition::type, Function.identity()));

    private QualityFormCatalog() { }

    public static List<QualityFormDefinition> all() {
        return FORMS;
    }

    public static QualityFormDefinition get(QualityFormType type) {
        QualityFormDefinition definition = BY_TYPE.get(type);
        if (definition == null) throw new IllegalArgumentException("Unsupported Quality form type.");
        return definition;
    }

    private static List<QualityFieldDefinition> fields(String... items) {
        return java.util.Arrays.stream(items).map(item -> {
            int separator = item.indexOf('|');
            return QualityFieldDefinition.header(item.substring(0, separator), item.substring(separator + 1));
        }).toList();
    }

    private static QualityFieldDefinition f(String code, String label) {
        return QualityFieldDefinition.parameter(code, label);
    }

    private static QualityFieldDefinition f(String code, String label, String specification, String method) {
        return QualityFieldDefinition.parameter(code, label, specification, method);
    }
}
