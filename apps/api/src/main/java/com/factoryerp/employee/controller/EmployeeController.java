package com.factoryerp.employee.controller;
import com.factoryerp.employee.service.EmployeeService;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/employees")
public class EmployeeController {
 private final EmployeeService service;
 public EmployeeController(EmployeeService service){this.service=service;}
 @GetMapping @PreAuthorize("hasAuthority('employee:read')")
 public List<EmployeeService.EmployeeView> list(@RequestParam(required=false) String q,@RequestParam(defaultValue="false") boolean archived){
  return service.list(q,archived);
 }
 @GetMapping("/me")
 public EmployeeService.EmployeeView me(@AuthenticationPrincipal ErpPrincipal user){return service.getForUser(user.getEmployeeId());}
 @GetMapping("/{id}") @PreAuthorize("hasAuthority('employee:read')")
 public EmployeeService.EmployeeView get(@PathVariable UUID id){return service.get(id);}
 @PostMapping @PreAuthorize("hasAuthority('employee:write')")
 public EmployeeService.EmployeeView create(@Valid @RequestBody EmployeeInput body,@AuthenticationPrincipal ErpPrincipal user){
  return service.create(body.toRequest(),user.getAccountId());
 }
 @PutMapping("/{id}") @PreAuthorize("hasAuthority('employee:write')")
 public EmployeeService.EmployeeView update(@PathVariable UUID id,@Valid @RequestBody EmployeeInput body,@AuthenticationPrincipal ErpPrincipal user){
  return service.update(id,body.toRequest(),user.getAccountId());
 }
 @PostMapping("/{id}/archive") @PreAuthorize("hasAuthority('employee:write')")
 public void archive(@PathVariable UUID id,@RequestBody(required=false) Reason body,@AuthenticationPrincipal ErpPrincipal user){
  service.archive(id,user.getAccountId(),body==null?null:body.reason());
 }
 @PostMapping("/{id}/restore") @PreAuthorize("hasAuthority('employee:write')")
 public EmployeeService.EmployeeView restore(@PathVariable UUID id,@RequestBody(required=false) Reason body,@AuthenticationPrincipal ErpPrincipal user){
  return service.restore(id,user.getAccountId(),body==null?null:body.reason());
 }
 @GetMapping("/{id}/daily-rates") @PreAuthorize("hasAuthority('employee:read')")
 public List<EmployeeService.DailyRateView> rates(@PathVariable UUID id){return service.dailyRates(id);}
 @PostMapping("/{id}/daily-rates") @PreAuthorize("hasAuthority('employee:write')")
 public List<EmployeeService.DailyRateView> addRate(@PathVariable UUID id,@Valid @RequestBody DailyRateInput body,@AuthenticationPrincipal ErpPrincipal user){
  return service.addDailyRate(id,body.dailyRate(),body.effectiveFrom(),user.getAccountId());
 }
 public record EmployeeInput(@NotBlank @Size(max=150) String fullName,@Size(max=4000) String address,
  @Size(max=30) String phone,@Email @Size(max=254) String email,@NotBlank @Size(max=100) String designation,
  @NotBlank String departmentCode,@NotNull LocalDate joiningDate,@DecimalMin("0.01") BigDecimal dailyWage,
  LocalDate dailyRateEffectiveFrom){
  EmployeeService.EmployeeRequest toRequest(){return new EmployeeService.EmployeeRequest(fullName,address,phone,email,designation,departmentCode,joiningDate,dailyWage,dailyRateEffectiveFrom);}
 }
 public record DailyRateInput(@NotNull @DecimalMin("0.01") BigDecimal dailyRate,@NotNull LocalDate effectiveFrom){}
 public record Reason(@Size(max=500) String reason){}
}
