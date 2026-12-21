package com.factoryerp.production.domain;
import java.math.BigDecimal;
public final class ProductionRules {
 private ProductionRules(){}
 public static boolean canAdvance(ProductionStage from, ProductionStage to){
  if(from==null || to==null) return false;
  return switch(from){
   case CORRUGATION -> to==ProductionStage.PRINTING_SLOTTING;
   case PRINTING_SLOTTING -> to==ProductionStage.PASTING_GLUING;
   case PASTING_GLUING -> to==ProductionStage.BUNDLING;
   case BUNDLING -> false;
  };
 }
 public static BigDecimal remainingWip(BigDecimal available, BigDecimal issue){
  if(available==null || issue==null || available.signum()<0 || issue.signum()<=0) throw new IllegalArgumentException("WIP must be non-negative and issue must be positive");
  BigDecimal remaining=available.subtract(issue);
  if(remaining.signum()<0) throw new IllegalArgumentException("Insufficient corrugated WIP");
  return remaining;
 }
 public static int bundleCountForBoxes(int boxes){
  if(boxes<=0 || boxes%25!=0) throw new IllegalArgumentException("Bundled output must be a positive multiple of 25 boxes");
  return boxes/25;
 }
 public static boolean mayCompleteJob(boolean stagesComplete, boolean quantitiesReconciled, boolean qualityCleared){
  return stagesComplete && quantitiesReconciled && qualityCleared;
 }
 public static boolean isReconciled(BigDecimal input, BigDecimal output, BigDecimal wastage){
  return input!=null && output!=null && wastage!=null && input.signum()>=0 && output.signum()>=0 && wastage.signum()>=0 && output.add(wastage).compareTo(input)==0;
 }
}
