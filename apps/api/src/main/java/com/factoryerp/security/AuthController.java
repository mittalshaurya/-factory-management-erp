package com.factoryerp.security;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.security.web.csrf.CsrfToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;
import com.factoryerp.common.NotFoundException;
@RestController @RequestMapping("/api/auth")
public class AuthController {
 private final AuthenticationManager authenticationManager;
 private final SecurityContextRepository contextRepository;
 private final UserAccountRepository accounts;
 private final PasswordEncoder encoder;
 public AuthController(AuthenticationManager authenticationManager,SecurityContextRepository contextRepository,
                        UserAccountRepository accounts,PasswordEncoder encoder){
  this.authenticationManager=authenticationManager;this.contextRepository=contextRepository;this.accounts=accounts;this.encoder=encoder;
 }
 @GetMapping("/csrf") public CsrfResponse csrf(CsrfToken token){return new CsrfResponse(token.getToken());}
 @PostMapping("/login") @Transactional
 public AccountSummary login(@Valid @RequestBody LoginRequest input,HttpServletRequest request,HttpServletResponse response){
  Authentication authentication=authenticationManager.authenticate(
   new UsernamePasswordAuthenticationToken(input.username().trim(),input.password()));
  request.getSession(true);
  request.changeSessionId();
  SecurityContext context=SecurityContextHolder.createEmptyContext();
  context.setAuthentication(authentication);SecurityContextHolder.setContext(context);
  contextRepository.saveContext(context,request,response);
  ErpPrincipal principal=(ErpPrincipal)authentication.getPrincipal();
  accounts.findById(principal.getAccountId()).ifPresent(UserAccount::markLogin);
  return summary(principal);
 }
 @GetMapping("/me") public AccountSummary me(@org.springframework.security.core.annotation.AuthenticationPrincipal ErpPrincipal user){return summary(user);}
 @PostMapping("/change-password") @Transactional
 public AccountSummary changePassword(@Valid @RequestBody ChangePasswordRequest input,
   @org.springframework.security.core.annotation.AuthenticationPrincipal ErpPrincipal principal,
   HttpServletRequest request,HttpServletResponse response){
  UserAccount account=accounts.findById(principal.getAccountId()).orElseThrow(()->new NotFoundException("Account not found."));
  if(!encoder.matches(input.currentPassword(),account.getPasswordHash())) throw new org.springframework.security.authentication.BadCredentialsException("Invalid current password.");
  account.changePassword(encoder.encode(input.newPassword()));
  ErpPrincipal refreshedPrincipal=new ErpPrincipal(account);
  Authentication refreshedAuthentication=new UsernamePasswordAuthenticationToken(
   refreshedPrincipal,null,refreshedPrincipal.getAuthorities());
  SecurityContext context=SecurityContextHolder.createEmptyContext();
  refreshedPrincipal.eraseCredentials();
  context.setAuthentication(refreshedAuthentication);
  SecurityContextHolder.setContext(context);
  contextRepository.saveContext(context,request,response);
  return summary(refreshedPrincipal);
 }
 private AccountSummary summary(ErpPrincipal p){
  return new AccountSummary(p.getAccountId(),p.getEmployeeId(),p.getUsername(),p.getRoleCode(),
    p.getAuthorities().stream().map(a->a.getAuthority()).sorted().toList(),p.isPasswordChangeRequired());
 }
 public record LoginRequest(@NotBlank @Size(max=80) String username,@NotBlank @Size(max=200) String password){}
 public record ChangePasswordRequest(@NotBlank String currentPassword,@NotBlank @Size(min=14,max=200) String newPassword){}
 public record CsrfResponse(String token){}
 public record AccountSummary(java.util.UUID accountId,java.util.UUID employeeId,String username,String role,
                              java.util.List<String> permissions,boolean passwordChangeRequired){}
}
