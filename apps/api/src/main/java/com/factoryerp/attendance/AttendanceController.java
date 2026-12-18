package com.factoryerp.attendance;
import com.factoryerp.employee.domain.AttendanceStatus;
import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/attendance")
public class AttendanceController {
 private final AttendanceService service;
 public AttendanceController(AttendanceService service){this.service=service;}
 @GetMapping @PreAuthorize("hasAuthority('attendance:read')")
 public List<AttendanceService.AttendanceView> list(@RequestParam @DateTimeFormat(pattern="yyyy-MM") YearMonth month){return service.list(month);}
 @GetMapping("/me")
 public List<AttendanceService.AttendanceView> own(@RequestParam @DateTimeFormat(pattern="yyyy-MM") YearMonth month,
   @AuthenticationPrincipal ErpPrincipal user){return service.own(user.getEmployeeId(),month);}
 @PostMapping @PreAuthorize("hasAuthority('attendance:write')")
 public AttendanceService.AttendanceView create(@Valid @RequestBody AttendanceInput input,@AuthenticationPrincipal ErpPrincipal user){
  return service.create(input.employeeId(),input.attendanceDate(),input.status(),input.note(),user.getAccountId());
 }
 @PutMapping("/{id}") @PreAuthorize("hasAuthority('attendance:write')")
 public AttendanceService.AttendanceView update(@PathVariable UUID id,@Valid @RequestBody AttendanceCorrection input,
   @AuthenticationPrincipal ErpPrincipal user){return service.update(id,input.status(),input.note(),user.getAccountId());}
 public record AttendanceInput(@NotNull UUID employeeId,@NotNull LocalDate attendanceDate,@NotNull AttendanceStatus status,
  @Size(max=500) String note){}
 public record AttendanceCorrection(@NotNull AttendanceStatus status,@Size(max=500) String note){}
}
