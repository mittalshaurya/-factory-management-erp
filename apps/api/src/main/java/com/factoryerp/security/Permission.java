package com.factoryerp.security;
import jakarta.persistence.*;
@Entity @Table(name="permissions")
public class Permission {
 @Id @Column(length=80) private String code;
 @Column(length=200) private String description;
 protected Permission(){}
 public String getCode(){return code;}
}
