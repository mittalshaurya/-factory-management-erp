package com.factoryerp.security;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.CredentialsContainer;
import java.util.Collection;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
public class ErpPrincipal implements UserDetails, CredentialsContainer {
 private final UUID accountId; private final UUID employeeId; private final String username; private String password;
 private final boolean enabled; private final boolean passwordChangeRequired; private final String roleCode; private final long authVersion;
 private final Set<GrantedAuthority> authorities;
 public ErpPrincipal(UserAccount account) {
  accountId=account.getId(); employeeId=account.getEmployee()==null?null:account.getEmployee().getId();
  username=account.getUsername();password=account.getPasswordHash();enabled=account.isEnabled();
  passwordChangeRequired=account.isPasswordChangeRequired();roleCode=account.getRole().getCode();authVersion=account.getAuthVersion();
  authorities=account.getRole().getPermissions().stream().map(p->new SimpleGrantedAuthority(p.getCode())).collect(Collectors.toUnmodifiableSet());
 }
 @Override public Collection<? extends GrantedAuthority> getAuthorities(){return authorities;}
 @Override public String getPassword(){return password;}
 @Override public String getUsername(){return username;}
 @Override public boolean isAccountNonExpired(){return true;}
 @Override public boolean isAccountNonLocked(){return enabled;}
 @Override public boolean isCredentialsNonExpired(){return true;}
 @Override public boolean isEnabled(){return enabled;}
 public UUID getAccountId(){return accountId;} public UUID getEmployeeId(){return employeeId;}
 public boolean isPasswordChangeRequired(){return passwordChangeRequired;} public String getRoleCode(){return roleCode;} public long getAuthVersion(){return authVersion;}
 @Override public void eraseCredentials(){password=null;}
}
