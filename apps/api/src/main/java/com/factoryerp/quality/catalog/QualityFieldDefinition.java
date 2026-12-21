package com.factoryerp.quality.catalog;

/**
 * Source-faithful field metadata. Empty specification/method values mean the
 * source form does not provide one; no numeric default is inferred.
 */
public record QualityFieldDefinition(
        String code,
        String label,
        String sourceSpecification,
        String testMethod
) {
    public QualityFieldDefinition {
        if (code == null || code.isBlank()) throw new IllegalArgumentException("Field code is required.");
        if (label == null || label.isBlank()) throw new IllegalArgumentException("Field label is required.");
        sourceSpecification = sourceSpecification == null ? "" : sourceSpecification;
        testMethod = testMethod == null ? "" : testMethod;
    }

    public static QualityFieldDefinition header(String code, String label) {
        return new QualityFieldDefinition(code, label, "", "");
    }

    public static QualityFieldDefinition parameter(String code, String label) {
        return new QualityFieldDefinition(code, label, "", "");
    }

    public static QualityFieldDefinition parameter(String code, String label, String sourceSpecification, String testMethod) {
        return new QualityFieldDefinition(code, label, sourceSpecification, testMethod);
    }
}
