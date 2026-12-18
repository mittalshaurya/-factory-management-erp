package com.factoryerp.employee.service;
import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.employee.domain.*;
import com.factoryerp.employee.repository.*;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;
@Service
public class EmployeeService {
 private final EmployeeRepository employees;private final DepartmentRepository departments;private final EmployeeDailyRateRepository rates;
 private final UserAccountRepository accounts;private final EmployeeQrCodeRepository qrCodes;private final EmployeeCodeGenerator codes;
 private final AuditService audit;
 public EmployeeService(EmployeeRepository employees,DepartmentRepository departments,EmployeeDailyRateRepository rates,
   UserAccountRepository accounts,EmployeeQrCodeRepository qrCodes,EmployeeCodeGenerator codes,AuditService audit){
  this.employees=employees;this.departments=departments;this.rates=rates;this.accounts=accounts;this.qrCodes=qrCodes;this.codes=codes;this.audit=audit;
 }
 @Transactional(readOnly=true)
 public List<EmployeeView> list(String search,boolean archived){
  List<Employee> rows;
  if(search!=null&&!search.isBlank()) rows=employees.findByFullNameContainingIgnoreCaseOrEmployeeCodeContainingIgnoreCaseOrderByEmployeeCode(search.trim(),search.trim());
  else rows=employees.findAll();
  EmploymentStatus target=archived?EmploymentStatus.ARCHIVED:null;
  return rows.stream().filter(e->archived?e.getEmploymentStatus()==target:e.getEmploymentStatus()!=EmploymentStatus.ARCHIVED)
    .sorted(Comparator.comparing(Employee::getEmployeeCode)).map(this::view).toList();
 }
 @Transactional(readOnly=true)
 public EmployeeView get(UUID id){return view(find(id));}
 @Transactional(readOnly=true)
 public EmployeeView getForUser(UUID employeeId){if(employeeId==null)throw new NotFoundException("No employee profile is linked to this account.");return get(employeeId);}
 @Transactional
 public EmployeeView create(EmployeeRequest input,UUID actorId){
  Department dept=department(input.departmentCode());
  Employee employee=new Employee(codes.next(),input.fullName(),input.address(),input.phone(),input.email(),
    input.designation(),dept,input.joiningDate());
  employees.save(employee);
  if(input.dailyWage()!=null){
   LocalDate effective=input.dailyRateEffectiveFrom()==null?input.joiningDate():input.dailyRateEffectiveFrom();
   if(effective.isBefore(employee.getJoiningDate()))throw new IllegalArgumentException("Daily wage cannot start before the employee joining date.");
   rates.save(new EmployeeDailyRate(employee,input.dailyWage(),effective,null));
  }
  audit.record(actorId,"EMPLOYEE_CREATED","EMPLOYEE",employee.getId(),"Employee created",null,snapshot(employee));
  return view(employee);
 }
 @Transactional
 public EmployeeView update(UUID id,EmployeeRequest input,UUID actorId){
  Employee employee=find(id);
  if(employee.getEmploymentStatus()==EmploymentStatus.ARCHIVED)throw new ConflictException("Restore the employee before editing the profile.");
  Map<String,Object> before=snapshot(employee);
  employee.updateProfile(input.fullName(),input.address(),input.phone(),input.email(),input.designation(),
    department(input.departmentCode()),input.joiningDate());
  if(input.dailyWage()!=null){
   LocalDate effective=input.dailyRateEffectiveFrom()==null?LocalDate.now():input.dailyRateEffectiveFrom();
   addDailyRate(id,input.dailyWage(),effective,actorId);
  }
  audit.record(actorId,"EMPLOYEE_UPDATED","EMPLOYEE",employee.getId(),"Employee profile updated",before,snapshot(employee));
  return view(employee);
 }
 @Transactional
 public void archive(UUID id,UUID actorId,String reason){
  Employee employee=find(id);if(employee.getEmploymentStatus()==EmploymentStatus.ARCHIVED)return;
  Map<String,Object> before=snapshot(employee);
  employee.archive();
  accounts.findByEmployeeId(id).ifPresent(UserAccount::disable);
  qrCodes.findAllByEmployeeIdAndRevokedAtIsNull(id).forEach(EmployeeQrCode::revoke);
  audit.record(actorId,"EMPLOYEE_ARCHIVED","EMPLOYEE",id,reason,before,snapshot(employee));
 }
 @Transactional
 public EmployeeView restore(UUID id,UUID actorId,String reason){
  Employee employee=find(id);
  if(employee.getEmploymentStatus()!=EmploymentStatus.ARCHIVED)throw new ConflictException("Employee is not archived.");
  Map<String,Object> before=snapshot(employee);employee.restore();
  // Restoring a profile deliberately does not re-enable its login or old QR codes.
  audit.record(actorId,"EMPLOYEE_RESTORED","EMPLOYEE",id,reason,before,snapshot(employee));
  return view(employee);
 }
 @Transactional
 public List<DailyRateView> addDailyRate(UUID id,BigDecimal amount,LocalDate effectiveFrom,UUID actorId){
  Employee employee=find(id);
  if(employee.getEmploymentStatus()==EmploymentStatus.ARCHIVED)throw new ConflictException("Cannot change the wage of an archived employee.");
  if(effectiveFrom.isBefore(employee.getJoiningDate()))throw new IllegalArgumentException("Daily wage cannot start before the employee joining date.");
  List<EmployeeDailyRate> existing=rates.findAllByEmployeeIdOrderByEffectiveFromAsc(id);
  if(existing.stream().anyMatch(r->r.getEffectiveFrom().equals(effectiveFrom)))throw new ConflictException("A daily wage already starts on this date.");
  LocalDate newEnd=null;
  Optional<LocalDate> nextStart=existing.stream().map(EmployeeDailyRate::getEffectiveFrom).filter(d->d.isAfter(effectiveFrom)).min(LocalDate::compareTo);
  if(nextStart.isPresent())newEnd=nextStart.get().minusDays(1);
  for(EmployeeDailyRate old:existing){
   if(old.getEffectiveFrom().isBefore(effectiveFrom)&&(old.getEffectiveTo()==null||!old.getEffectiveTo().isBefore(effectiveFrom)))
    old.closeOn(effectiveFrom.minusDays(1));
  }
  EmployeeDailyRate rate=rates.save(new EmployeeDailyRate(employee,amount,effectiveFrom,newEnd));
  audit.record(actorId,"EMPLOYEE_DAILY_RATE_ADDED","EMPLOYEE_DAILY_RATE",rate.getId(),"Daily wage history changed",
    null,Map.of("employeeId",id.toString(),"dailyRate",rate.getDailyRate().toPlainString(),"effectiveFrom",effectiveFrom.toString(),
    "effectiveTo",newEnd==null?"":newEnd.toString()));
  return rates.findAllByEmployeeIdOrderByEffectiveFromAsc(id).stream().map(this::rateView).toList();
 }
 @Transactional(readOnly=true)
 public List<DailyRateView> dailyRates(UUID id){find(id);return rates.findAllByEmployeeIdOrderByEffectiveFromAsc(id).stream().map(this::rateView).toList();}
 private Employee find(UUID id){return employees.findById(id).orElseThrow(()->new NotFoundException("Employee not found."));}
 private Department department(String code){return departments.findByCodeAndActiveTrue(code.trim().toUpperCase(Locale.ROOT))
   .orElseThrow(()->new NotFoundException("Department not found or inactive."));}
 private EmployeeView view(Employee e){
  BigDecimal current=rates.findAllByEmployeeIdOrderByEffectiveFromAsc(e.getId()).stream()
   .filter(r->!r.getEffectiveFrom().isAfter(LocalDate.now())&&(r.getEffectiveTo()==null||!r.getEffectiveTo().isBefore(LocalDate.now())))
   .max(Comparator.comparing(EmployeeDailyRate::getEffectiveFrom)).map(EmployeeDailyRate::getDailyRate).orElse(null);
  return new EmployeeView(e.getId(),e.getEmployeeCode(),e.getFullName(),e.getAddress(),e.getPhone(),e.getEmail(),
    e.getDesignation(),e.getDepartment().getCode(),e.getDepartment().getName(),e.getJoiningDate(),e.getEmploymentStatus(),current,e.getCreatedAt(),e.getUpdatedAt());
 }
 private DailyRateView rateView(EmployeeDailyRate r){return new DailyRateView(r.getId(),r.getDailyRate(),r.getEffectiveFrom(),r.getEffectiveTo());}
 private Map<String,Object> snapshot(Employee e){
  Map<String,Object> m=new LinkedHashMap<>();m.put("employeeCode",e.getEmployeeCode());m.put("fullName",e.getFullName());m.put("address",e.getAddress());
  m.put("phone",e.getPhone());m.put("email",e.getEmail());m.put("designation",e.getDesignation());
  m.put("department",e.getDepartment()==null?null:e.getDepartment().getCode());m.put("joiningDate",e.getJoiningDate().toString());
  m.put("employmentStatus",e.getEmploymentStatus().name());return m;
 }
 public record EmployeeRequest(String fullName,String address,String phone,String email,String designation,
  String departmentCode,LocalDate joiningDate,BigDecimal dailyWage,LocalDate dailyRateEffectiveFrom){}
 public record EmployeeView(UUID id,String employeeCode,String fullName,String address,String phone,String email,
  String designation,String departmentCode,String departmentName,LocalDate joiningDate,EmploymentStatus employmentStatus,
  BigDecimal currentDailyWage,java.time.Instant createdAt,java.time.Instant updatedAt){}
 public record DailyRateView(UUID id,BigDecimal dailyRate,LocalDate effectiveFrom,LocalDate effectiveTo){}
}
