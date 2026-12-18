package com.factoryerp.security;
import jakarta.persistence.*;
import java.util.HashSet;
import java.util.Set;
@Entity @Table(name="roles")
public class Role {
 @Id @Column(length=40) private String code;
 @Column(nullable=false,length=100) private String name;
 @ManyToMany(fetch=FetchType.EAGER)
 @JoinTable(name="role_permissions",joinColumns=@JoinColumn(name="role_code"),inverseJoinColumns=@JoinColumn(name="permission_code"))
 private Set<Permission> permissions=new HashSet<>();
 protected Role(){}
 public String getCode(){return code;} public String getName(){return name;} public Set<Permission> getPermissions(){return Set.copyOf(permissions);}
}
