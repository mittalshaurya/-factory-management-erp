package com.factoryerp.employee.service;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.employee.domain.AttendanceRecord;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.repository.AttendanceRecordRepository;
import com.factoryerp.employee.repository.EmployeeDailyRateRepository;
import com.factoryerp.employee.repository.EmployeeRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.YearMonth;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
@Service
public class WagePreviewService {
 private final EmployeeRepository employees;private final AttendanceRecordRepository attendance;private final EmployeeDailyRateRepository rates;
 public WagePreviewService(EmployeeRepository employees,AttendanceRecordRepository attendance,EmployeeDailyRateRepository rates){
  this.employees=employees;this.attendance=attendance;this.rates=rates;
 }
 @Transactional(readOnly=true)
 public WageCalculator.WagePreview preview(UUID employeeId,YearMonth month){
  Employee employee=employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  Map<java.time.LocalDate,com.factoryerp.employee.domain.AttendanceStatus> days=
   attendance.findAllByEmployeeIdAndAttendanceDateBetweenOrderByAttendanceDate(employeeId,month.atDay(1),month.atEndOfMonth())
    .stream().collect(Collectors.toMap(AttendanceRecord::getAttendanceDate,AttendanceRecord::getStatus));
  var rateRows=rates.findAllByEmployeeIdOrderByEffectiveFromAsc(employeeId).stream()
   .map(r->new WageCalculator.DailyRate(r.getEffectiveFrom(),r.getEffectiveTo(),r.getDailyRate())).toList();
  return WageCalculator.calculate(month,days,rateRows);
 }
}
