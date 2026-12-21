package com.factoryerp.production.domain;
import java.math.BigDecimal;
public record ReworkReference(String jobCardReference, String defectReference, BigDecimal quantity) {
 public ReworkReference {
  if(jobCardReference==null || jobCardReference.isBlank()) throw new IllegalArgumentException("Rework must reference its original Job Card");
  if(defectReference==null || defectReference.isBlank()) throw new IllegalArgumentException("Rework must reference a defect or hold");
  if(quantity==null || quantity.signum()<=0) throw new IllegalArgumentException("Rework quantity must be positive");
 }
}
