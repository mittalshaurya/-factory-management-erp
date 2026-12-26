package com.factoryerp.security;
import com.factoryerp.employee.domain.Employee;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="user_accounts")
public class UserAccount {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @OneToOne(fetch=FetchType.LAZY) @JoinColumn(name="employee_id",unique=true) private Employee employee;
 @ManyToOne(fetch=FetchType.EAGER,optional=false) @JoinColumn(name="role_code",nullable=false) private Role role;
 @Column(nullable=false,unique=true,length=80) private String username;
 @Column(name="password_hash",nullable=false,length=255) private String passwordHash;
 @Column(nullable=false) private boolean enabled=true;
 @Column(name="password_change_required",nullable=false) private boolean passwordChangeRequired=false;
 @Column(name="last_login_at") private Instant lastLoginAt;
 @Column(name="auth_version",nullable=false) private long authVersion=0;
 @CreationTimestamp @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt;
 @UpdateTimestamp @Column(name="updated_at",nullable=false) private Instant updatedAt;
 protected UserAccount(){}
 public UserAccount(Employee employee,Role role,String username,String hash){
  this.employee=employee;this.role=role;this.username=username.trim().toLowerCase(java.util.Locale.ROOT);
  this.passwordHash=hash;this.enabled=true;this.passwordChangeRequired=true;
 }
 public void disable(){if(enabled){enabled=false;authVersion++;}} public void enable(){if(!enabled){enabled=true;authVersion++;}}
 public void changePassword(String hash){passwordHash=hash;passwordChangeRequired=false;authVersion++;}
 public void resetPassword(String hash){passwordHash=hash;passwordChangeRequired=true;authVersion++;}
 public void changeRole(Role nextRole){if(nextRole==null)throw new IllegalArgumentException("A role is required");role=nextRole;authVersion++;}
 public void markLogin(){lastLoginAt=Instant.now();}
 public UUID getId(){return id;} public Employee getEmployee(){return employee;} public Role getRole(){return role;}
 public String getUsername(){return username;} public String getPasswordHash(){return passwordHash;}
 public boolean isEnabled(){return enabled;} public boolean isPasswordChangeRequired(){return passwordChangeRequired;}
 public Instant getLastLoginAt(){return lastLoginAt;} public long getAuthVersion(){return authVersion;}
}
