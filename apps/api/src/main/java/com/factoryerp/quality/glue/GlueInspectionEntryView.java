package com.factoryerp.quality.glue;

import java.util.UUID;

public record GlueInspectionEntryView(
        UUID id,
        int rowNumber,
        String timeLabel,
        String starchValue,
        String casticValue,
        String borexValue,
        String waterValue,
        String tankViscosity,
        String jelPointValue,
        String tankTemperature,
        String corrugationViscosity,
        String panelTemperature,
        String itemName,
        String productionValue
) { }
