package com.factoryerp.employee.domain;
import jakarta.persistence.*;
import java.util.UUID;
@Entity @Table(name="departments")
public class Department {
 @Id private UUID id;
 @Column(nullable=false, unique=true, length=40) private String code;
 @Column(nullable=false, length=100) private String name;
 @Column(nullable=false) private boolean active=true;
 protected Department() {}
 public UUID getId(){return id;} public String getCode(){return code;} public String getName(){return name;} public boolean isActive(){return active;}
}
