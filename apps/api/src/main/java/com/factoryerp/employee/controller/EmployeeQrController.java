package com.factoryerp.employee.controller;
import com.factoryerp.employee.service.EmployeeQrService;
import com.factoryerp.security.ErpPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.util.UUID;
@RestController
public class EmployeeQrController {
 private final EmployeeQrService service;
 public EmployeeQrController(EmployeeQrService service){this.service=service;}
 @PostMapping("/api/employees/{id}/qr") @PreAuthorize("hasAuthority('qr:manage')")
 public EmployeeQrService.QrView issue(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal user){return service.issue(id,user.getAccountId());}
 @GetMapping("/api/employees/{id}/qr") @PreAuthorize("hasAuthority('qr:manage')")
 public EmployeeQrService.QrView current(@PathVariable UUID id){return service.current(id);}
 @DeleteMapping("/api/employees/{id}/qr") @PreAuthorize("hasAuthority('qr:manage')")
 public void revoke(@PathVariable UUID id,@AuthenticationPrincipal ErpPrincipal user){service.revoke(id,user.getAccountId());}
 @GetMapping("/api/qr/{payload}") @PreAuthorize("hasAuthority('employee:read')")
 public EmployeeQrService.ResolvedQr resolve(@PathVariable String payload){return service.resolve(payload);}
}
