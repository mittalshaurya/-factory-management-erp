package com.factoryerp.security;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/accounts")
@PreAuthorize("hasAuthority('accounts:manage')")
public class AccountController {
 private final AccountService service;
 public AccountController(AccountService service){this.service=service;}
 @GetMapping public List<AccountService.AccountView> list(){return service.list();}
 @GetMapping("/roles") public List<AccountService.RoleView> roles(){return service.listAssignableRoles();}
 @PatchMapping("/{id}/role") public AccountService.AccountView role(@PathVariable UUID id,@Valid @RequestBody RoleChange body,@AuthenticationPrincipal ErpPrincipal actor){return service.changeRole(id,body.roleCode(),actor.getAccountId());}
 @PostMapping public AccountService.AccountView create(@Valid @RequestBody CreateAccount body,@AuthenticationPrincipal ErpPrincipal actor){
  return service.create(body.employeeId(),body.username(),body.roleCode(),body.initialPassword(),actor.getAccountId());
 }
 @PatchMapping("/{id}/enabled") public AccountService.AccountView enabled(@PathVariable UUID id,@RequestBody Enabled body,@AuthenticationPrincipal ErpPrincipal actor){
  return service.setEnabled(id,body.enabled(),actor.getAccountId());
 }
 @PostMapping("/{id}/reset-password") public AccountService.AccountView reset(@PathVariable UUID id,@Valid @RequestBody ResetPassword body,@AuthenticationPrincipal ErpPrincipal actor){
  return service.resetPassword(id,body.newPassword(),actor.getAccountId());
 }
 public record CreateAccount(@NotNull UUID employeeId,@NotBlank @Size(max=80) String username,@NotBlank String roleCode,
  @NotBlank @Size(min=14,max=200) String initialPassword){}
 public record RoleChange(@NotBlank @Size(max=40) String roleCode){}
 public record Enabled(@NotNull Boolean enabled){}
 public record ResetPassword(@NotBlank @Size(min=14,max=200) String newPassword){}
}
