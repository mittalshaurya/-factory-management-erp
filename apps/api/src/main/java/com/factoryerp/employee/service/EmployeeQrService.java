package com.factoryerp.employee.service;
import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.employee.domain.*;
import com.factoryerp.employee.repository.EmployeeQrCodeRepository;
import com.factoryerp.employee.repository.EmployeeRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.Map;
import java.util.UUID;
@Service
public class EmployeeQrService {
 private final EmployeeRepository employees;private final EmployeeQrCodeRepository qrCodes;private final AuditService audit;
 public EmployeeQrService(EmployeeRepository employees,EmployeeQrCodeRepository qrCodes,AuditService audit){
  this.employees=employees;this.qrCodes=qrCodes;this.audit=audit;
 }
 @Transactional
 public QrView issue(UUID employeeId,UUID actorId){
  Employee employee=employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  if(employee.getEmploymentStatus()!=EmploymentStatus.ACTIVE)throw new ConflictException("QR codes can only be issued to active employees.");
  qrCodes.findAllByEmployeeIdAndRevokedAtIsNull(employeeId).forEach(EmployeeQrCode::revoke);
  EmployeeQrCode qr=qrCodes.save(new EmployeeQrCode(employee,UUID.randomUUID().toString()));
  audit.record(actorId,"EMPLOYEE_QR_ISSUED","EMPLOYEE",employeeId,"Employee QR code issued",null,
    Map.of("qrId",qr.getId().toString(),"qrPayload",qr.getQrPayload()));
  return view(qr);
 }
 @Transactional(readOnly=true)
 public QrView current(UUID employeeId){
  employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  return qrCodes.findAllByEmployeeIdAndRevokedAtIsNull(employeeId).stream().findFirst().map(this::view)
   .orElseThrow(()->new NotFoundException("No active QR code exists for this employee."));
 }
 @Transactional
 public void revoke(UUID employeeId,UUID actorId){
  employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  var active=qrCodes.findAllByEmployeeIdAndRevokedAtIsNull(employeeId);
  active.forEach(EmployeeQrCode::revoke);
  audit.record(actorId,"EMPLOYEE_QR_REVOKED","EMPLOYEE",employeeId,"Employee QR code revoked",null,
    Map.of("revokedCount",active.size()));
 }
 @Transactional(readOnly=true)
 public ResolvedQr resolve(String payload){
  EmployeeQrCode qr=qrCodes.findByQrPayloadAndRevokedAtIsNull(payload).orElseThrow(()->new NotFoundException("QR code is invalid or has been revoked."));
  Employee employee=qr.getEmployee();
  if(employee.getEmploymentStatus()!=EmploymentStatus.ACTIVE)throw new NotFoundException("QR code is invalid or has been revoked.");
  return new ResolvedQr(employee.getEmployeeCode(),employee.getFullName(),employee.getDepartment().getName(),employee.getEmploymentStatus());
 }
 private QrView view(EmployeeQrCode q){return new QrView(q.getId(),q.getEmployee().getId(),q.getQrPayload(),q.getCreatedAt());}
 public record QrView(UUID id,UUID employeeId,String qrPayload,java.time.Instant createdAt){}
 public record ResolvedQr(String employeeCode,String fullName,String department,EmploymentStatus employmentStatus){}
}
