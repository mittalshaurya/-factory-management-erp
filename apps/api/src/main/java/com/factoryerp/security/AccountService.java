package com.factoryerp.security;
import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.domain.EmploymentStatus;
import com.factoryerp.employee.repository.EmployeeRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.Map;
import java.util.UUID;
@Service
public class AccountService {
 private final UserAccountRepository accounts;private final EmployeeRepository employees;private final RoleRepository roles;
 private final PasswordEncoder encoder;private final AuditService audit;
 public AccountService(UserAccountRepository accounts,EmployeeRepository employees,RoleRepository roles,PasswordEncoder encoder,AuditService audit){
  this.accounts=accounts;this.employees=employees;this.roles=roles;this.encoder=encoder;this.audit=audit;
 }
 @Transactional(readOnly=true) public List<AccountView> list(){
  return accounts.findAll().stream().map(this::view).toList();
 }
 @Transactional(readOnly=true) public List<RoleView> listAssignableRoles(){return roles.findAll().stream().filter(r->!"ADMIN".equals(r.getCode())).map(r->new RoleView(r.getCode(),r.getName())).sorted(java.util.Comparator.comparing(RoleView::name)).toList();}
 @Transactional public AccountView changeRole(UUID id,String roleCode,UUID actor){
  UserAccount account=find(id);
  if("ADMIN".equals(account.getRole().getCode()))throw new ConflictException("Administrator accounts cannot be changed through ordinary role assignment.");
  String normalized=roleCode==null?"":roleCode.trim().toUpperCase(java.util.Locale.ROOT);
  if(normalized.isBlank()||"ADMIN".equals(normalized))throw new ConflictException("Choose a non-administrator role.");
  Role next=roles.findByCode(normalized).orElseThrow(()->new NotFoundException("Role not found."));
  String before=account.getRole().getCode();
  if(before.equals(next.getCode()))return view(account);
  account.changeRole(next);
  audit.record(actor,"ACCOUNT_ROLE_CHANGED","USER_ACCOUNT",id,"Account role changed; existing sessions invalidated",
   Map.of("role",before),Map.of("role",next.getCode(),"authVersion",account.getAuthVersion()));
  return view(account);
 }
 @Transactional public AccountView create(UUID employeeId,String username,String roleCode,String initialPassword,UUID actor){
  if(accounts.existsByUsernameIgnoreCase(username))throw new ConflictException("Username is already in use.");
  Employee employee=employees.findById(employeeId).orElseThrow(()->new NotFoundException("Employee not found."));
  if(employee.getEmploymentStatus()!=EmploymentStatus.ACTIVE)throw new ConflictException("Only active employees can receive a login.");
  if(accounts.findByEmployeeId(employeeId).isPresent())throw new ConflictException("This employee already has a login account.");
  String normalizedRole=roleCode.toUpperCase(java.util.Locale.ROOT);
  if("ADMIN".equals(normalizedRole))throw new ConflictException("Additional administrator accounts must be provisioned through a separate privileged workflow.");
  Role role=roles.findByCode(normalizedRole).orElseThrow(()->new NotFoundException("Role not found."));
  UserAccount account=accounts.save(new UserAccount(employee,role,username,encoder.encode(initialPassword)));
  audit.record(actor,"ACCOUNT_CREATED","USER_ACCOUNT",account.getId(),"Employee login created",null,
   Map.of("username",account.getUsername(),"employeeId",employeeId.toString(),"role",role.getCode()));
  return view(account);
 }
 @Transactional public AccountView setEnabled(UUID id,boolean enabled,UUID actor){
  UserAccount account=find(id);boolean before=account.isEnabled();
  if(!enabled && "ADMIN".equals(account.getRole().getCode()) && accounts.countByRoleCodeAndEnabledTrue("ADMIN")<=1)
   throw new ConflictException("The last active administrator cannot be disabled.");
  if(enabled)account.enable();else account.disable();
  audit.record(actor,enabled?"ACCOUNT_ENABLED":"ACCOUNT_DISABLED","USER_ACCOUNT",id,"Account status changed",
   Map.of("enabled",before),Map.of("enabled",account.isEnabled()));
  return view(account);
 }
 @Transactional public AccountView resetPassword(UUID id,String newPassword,UUID actor){
  UserAccount account=find(id);account.resetPassword(encoder.encode(newPassword));
  audit.record(actor,"ACCOUNT_PASSWORD_RESET","USER_ACCOUNT",id,"Administrator reset account password",null,Map.of("passwordChangeRequired",true));
  return view(account);
 }
 private UserAccount find(UUID id){return accounts.findById(id).orElseThrow(()->new NotFoundException("User account not found."));}
 private AccountView view(UserAccount a){return new AccountView(a.getId(),a.getEmployee()==null?null:a.getEmployee().getId(),
  a.getEmployee()==null?null:a.getEmployee().getEmployeeCode(),a.getUsername(),a.getRole().getCode(),a.isEnabled(),a.isPasswordChangeRequired(),a.getLastLoginAt());}
 public record RoleView(String code,String name){}
 public record AccountView(UUID id,UUID employeeId,String employeeCode,String username,String roleCode,boolean enabled,
  boolean passwordChangeRequired,java.time.Instant lastLoginAt){}
}
