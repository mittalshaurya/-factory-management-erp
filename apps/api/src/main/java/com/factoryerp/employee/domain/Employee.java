package com.factoryerp.employee.domain;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
@Entity @Table(name="employees")
public class Employee {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @Column(name="employee_code", nullable=false, unique=true, length=24) private String employeeCode;
 @Column(name="full_name", nullable=false, length=150) private String fullName;
 @Column(columnDefinition="text") private String address;
 @Column(length=30) private String phone;
 @Column(length=254) private String email;
 @Column(nullable=false, length=100) private String designation;
 @ManyToOne(fetch=FetchType.LAZY, optional=false) @JoinColumn(name="department_id", nullable=false) private Department department;
 @Column(name="joining_date", nullable=false) private LocalDate joiningDate;
 @Enumerated(EnumType.STRING) @Column(name="employment_status", nullable=false, length=20) private EmploymentStatus employmentStatus=EmploymentStatus.ACTIVE;
 @Column(name="archived_at") private Instant archivedAt;
 @CreationTimestamp @Column(name="created_at", nullable=false, updatable=false) private Instant createdAt;
 @UpdateTimestamp @Column(name="updated_at", nullable=false) private Instant updatedAt;
 @Version private long version;
 protected Employee() {}
 public Employee(String code,String name,String address,String phone,String email,String designation,Department dept,LocalDate joining){
  this.employeeCode=code; updateProfile(name,address,phone,email,designation,dept,joining); this.employmentStatus=EmploymentStatus.ACTIVE;
 }
 public void updateProfile(String name,String address,String phone,String email,String designation,Department dept,LocalDate joining){
  this.fullName=name==null?null:name.trim(); this.address=address==null?null:address.trim(); this.phone=phone==null?null:phone.trim();
  this.email=email==null?null:email.trim(); this.designation=designation==null?null:designation.trim(); this.department=dept; this.joiningDate=joining;
 }
 public void archive(){this.employmentStatus=EmploymentStatus.ARCHIVED;this.archivedAt=Instant.now();}
 public void restore(){this.employmentStatus=EmploymentStatus.ACTIVE;this.archivedAt=null;}
 public UUID getId(){return id;} public String getEmployeeCode(){return employeeCode;} public String getFullName(){return fullName;}
 public String getAddress(){return address;} public String getPhone(){return phone;} public String getEmail(){return email;}
 public String getDesignation(){return designation;} public Department getDepartment(){return department;} public LocalDate getJoiningDate(){return joiningDate;}
 public EmploymentStatus getEmploymentStatus(){return employmentStatus;} public Instant getArchivedAt(){return archivedAt;}
 public Instant getCreatedAt(){return createdAt;} public Instant getUpdatedAt(){return updatedAt;}
}
