package com.factoryerp.attendance;
import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.common.FactoryBusinessDate;
import com.factoryerp.employee.domain.*;
import com.factoryerp.employee.repository.AttendanceRecordRepository;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.Map;
import java.util.UUID;
@Service
public class AttendanceService {
 private final AttendanceRecordRepository records;private final EmployeeRepository employees;
 private final UserAccountRepository accounts;private final AuditService audit;
 public AttendanceService(AttendanceRecordRepository records,EmployeeRepository employees,UserAccountRepository accounts,AuditService audit){
  this.records=records;this.employees=employees;this.accounts=accounts;this.audit=audit;
 }
 @Transactional(readOnly=true)
 public List<AttendanceView> list(YearMonth month){
  return records.findAllByAttendanceDateBetweenOrderByAttendanceDate(month.atDay(1),month.atEndOfMonth()).stream().map(this::view).toList();
 }
 @Transactional(readOnly=true)
 public List<AttendanceView> own(UUID employeeId,YearMonth month){
  if(employeeId==null)throw new NotFoundException("No employee profile is linked to this account.");
  return records.findAllByEmployeeIdAndAttendanceDateBetweenOrderByAttendanceDate(employeeId,month.atDay(1),month.atEndOfMonth())
   .stream().map(this::view).toList();
 }
 @Transactional
 public AttendanceView create(UUID employeeId,LocalDate date,AttendanceStatus status,String note,UUID actorId){
  Employee employee=employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  validateDate(date,employee.getJoiningDate());
  if(employee.getEmploymentStatus()!=EmploymentStatus.ACTIVE)throw new ConflictException("Attendance can only be recorded for active employees.");
  if(records.existsByEmployeeIdAndAttendanceDate(employeeId,date))throw new ConflictException("Attendance already exists for this employee and date.");
  UserAccount actor=actor(actorId);
  AttendanceRecord saved=records.save(new AttendanceRecord(employee,date,status,note,actor));
  audit.record(actorId,"ATTENDANCE_RECORDED","ATTENDANCE",saved.getId(),"Attendance recorded",null,snapshot(saved));
  return view(saved);
 }
 @Transactional
 public AttendanceView update(UUID recordId,AttendanceStatus status,String note,UUID actorId){
  AttendanceRecord record=records.findById(recordId).orElseThrow(()->new NotFoundException("Attendance record not found."));
  validateDate(record.getAttendanceDate(),record.getEmployee().getJoiningDate());
  Map<String,Object> before=snapshot(record);
  record.update(status,note,actor(actorId));
  audit.record(actorId,"ATTENDANCE_UPDATED","ATTENDANCE",recordId,"Attendance corrected",before,snapshot(record));
  return view(record);
 }
 private void validateDate(LocalDate date,LocalDate joiningDate){
  if(date==null)throw new IllegalArgumentException("Attendance date is required.");
  if(date.isAfter(FactoryBusinessDate.today()))throw new IllegalArgumentException("Future attendance cannot be recorded.");
  if(date.isBefore(joiningDate))throw new IllegalArgumentException("Attendance cannot be recorded before the employee joining date.");
 }
 private UserAccount actor(UUID id){return accounts.findById(id).orElseThrow(()->new NotFoundException("User account not found."));}
 private AttendanceView view(AttendanceRecord r){
  return new AttendanceView(r.getId(),r.getEmployee().getId(),r.getEmployee().getEmployeeCode(),
   r.getEmployee().getFullName(),r.getAttendanceDate(),r.getStatus(),r.getNote(),
   r.getRecordedBy().getUsername(),r.getUpdatedBy().getUsername());
 }
 private Map<String,Object> snapshot(AttendanceRecord r){
  return Map.of("employeeId",r.getEmployee().getId().toString(),"attendanceDate",r.getAttendanceDate().toString(),
   "status",r.getStatus().name(),"note",r.getNote()==null?"":r.getNote());
 }
 public record AttendanceView(UUID id,UUID employeeId,String employeeCode,String employeeName,LocalDate attendanceDate,
  AttendanceStatus status,String note,String recordedBy,String updatedBy){}
}
