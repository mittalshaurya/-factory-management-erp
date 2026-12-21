package com.factoryerp.quality.report;

public record QualitySpecialAttentionMonthlySummary(
        int year,
        int month,
        long total,
        long open,
        long secondaryRecorded,
        long passed,
        long failed,
        long unattended
) { }
