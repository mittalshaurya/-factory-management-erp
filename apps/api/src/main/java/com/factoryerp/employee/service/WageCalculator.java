package com.factoryerp.employee.service;
import com.factoryerp.employee.domain.AttendanceStatus;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
public final class WageCalculator {
 private WageCalculator(){}
 public record DailyRate(LocalDate effectiveFrom,LocalDate effectiveTo,BigDecimal amount){
  public DailyRate{
   if(effectiveFrom==null||amount==null||amount.signum()<=0)throw new IllegalArgumentException("A valid effective date and positive daily rate are required.");
   if(effectiveTo!=null&&effectiveTo.isBefore(effectiveFrom))throw new IllegalArgumentException("Daily-rate end date cannot precede its start date.");
   amount=amount.setScale(2,RoundingMode.HALF_UP);
  }
  boolean appliesOn(LocalDate date){return !date.isBefore(effectiveFrom)&&(effectiveTo==null||!date.isAfter(effectiveTo));}
 }
 public record WagePreview(YearMonth month,int presentDays,int paidLeaveDays,int halfDays,int absentDays,BigDecimal totalAmount){}
 private static BigDecimal rateFor(LocalDate date,List<DailyRate> rates){
  return rates.stream().filter(rate->rate.appliesOn(date)).findFirst()
    .orElseThrow(()->new IllegalStateException("No daily wage is configured for "+date+".")).amount();
 }
 public static WagePreview calculate(YearMonth month,Map<LocalDate,AttendanceStatus> attendance,List<DailyRate> rates){
  if(month==null||attendance==null||rates==null)throw new IllegalArgumentException("Month, attendance and daily rates are required.");
  List<DailyRate> ordered=rates.stream().sorted(Comparator.comparing(DailyRate::effectiveFrom).reversed()).toList();
  int present=0,paid=0,half=0,absent=0;BigDecimal total=BigDecimal.ZERO;
  for(var entry:attendance.entrySet()){
   LocalDate date=entry.getKey();AttendanceStatus status=entry.getValue();
   if(date==null||status==null)throw new IllegalArgumentException("Attendance dates and statuses cannot be null.");
   if(!YearMonth.from(date).equals(month))continue;
   switch(status){
    case PRESENT->{present++;total=total.add(rateFor(date,ordered));}
    case PAID_LEAVE->{paid++;total=total.add(rateFor(date,ordered));}
    case HALF_DAY->{half++;total=total.add(rateFor(date,ordered).divide(BigDecimal.valueOf(2),2,RoundingMode.HALF_UP));}
    case ABSENT->absent++;
   }
  }
  return new WagePreview(month,present,paid,half,absent,total.setScale(2,RoundingMode.HALF_UP));
 }
}
