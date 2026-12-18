package com.factoryerp.employee.domain;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.UUID;
@Entity @Table(name="employee_daily_rates")
public class EmployeeDailyRate {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="employee_id",nullable=false) private Employee employee;
 @Column(name="daily_rate",nullable=false,precision=12,scale=2) private BigDecimal dailyRate;
 @Column(name="effective_from",nullable=false) private LocalDate effectiveFrom;
 @Column(name="effective_to") private LocalDate effectiveTo;
 protected EmployeeDailyRate(){}
 public EmployeeDailyRate(Employee employee,BigDecimal rate,LocalDate from,LocalDate to){
  if(rate==null||rate.signum()<=0)throw new IllegalArgumentException("Daily wage must be greater than zero.");
  if(from==null||(to!=null&&to.isBefore(from)))throw new IllegalArgumentException("Invalid daily wage effective dates.");
  this.employee=employee;this.dailyRate=rate.setScale(2,RoundingMode.HALF_UP);this.effectiveFrom=from;this.effectiveTo=to;
 }
 public void closeOn(LocalDate date){
  if(date.isBefore(effectiveFrom))throw new IllegalArgumentException("Daily wage period cannot end before it starts.");
  this.effectiveTo=date;
 }
 public UUID getId(){return id;} public Employee getEmployee(){return employee;} public BigDecimal getDailyRate(){return dailyRate;}
 public LocalDate getEffectiveFrom(){return effectiveFrom;} public LocalDate getEffectiveTo(){return effectiveTo;}
}
