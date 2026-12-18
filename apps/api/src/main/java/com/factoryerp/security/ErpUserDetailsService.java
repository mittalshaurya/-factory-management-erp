package com.factoryerp.security;
import com.factoryerp.common.NotFoundException;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
@Service
public class ErpUserDetailsService implements UserDetailsService {
 private final UserAccountRepository accounts;
 public ErpUserDetailsService(UserAccountRepository accounts){this.accounts=accounts;}
 @Override @Transactional(readOnly=true)
 public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
  return accounts.findByUsernameIgnoreCase(username.trim())
   .map(ErpPrincipal::new)
   .orElseThrow(()->new UsernameNotFoundException("Invalid username or password."));
 }
}
