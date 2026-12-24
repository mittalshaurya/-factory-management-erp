package com.factoryerp.production.domain;
import java.math.BigDecimal;
import java.time.LocalDate;
public record ProductionStageRun(ProductionStage stage, LocalDate operationDate, BigDecimal outputQuantity, BigDecimal wastageQuantity, String unit) {
 public ProductionStageRun {
  if(stage==null || operationDate==null || outputQuantity==null || wastageQuantity==null || unit==null || unit.isBlank()) throw new IllegalArgumentException("Stage run fields are required");
  if(outputQuantity.signum()<0 || wastageQuantity.signum()<0) throw new IllegalArgumentException("Stage quantities cannot be negative");
 }
}
