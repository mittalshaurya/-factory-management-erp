package com.factoryerp.security;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
@Component
@ConditionalOnProperty(name="erp.bootstrap.admin.enabled",havingValue="true")
public class AdminBootstrapRunner implements ApplicationRunner {
 private final UserAccountRepository accounts;private final RoleRepository roles;private final PasswordEncoder encoder;
 private final org.springframework.core.env.Environment environment;
 public AdminBootstrapRunner(UserAccountRepository accounts,RoleRepository roles,PasswordEncoder encoder,
                             org.springframework.core.env.Environment environment){
  this.accounts=accounts;this.roles=roles;this.encoder=encoder;this.environment=environment;
 }
 @Override @Transactional public void run(ApplicationArguments args){
  if(accounts.existsByRoleCode("ADMIN"))return;
  String username=environment.getProperty("erp.bootstrap.admin.username","");
  String password=environment.getProperty("erp.bootstrap.admin.password","");
  if(username.isBlank()||password.length()<14)throw new IllegalStateException("Admin bootstrap requires a username and a password of at least 14 characters.");
  Role admin=roles.findByCode("ADMIN").orElseThrow(()->new IllegalStateException("ADMIN role is missing; apply the reviewed database migration first."));
  accounts.save(new UserAccount(null,admin,username,encoder.encode(password)));
 }
}
