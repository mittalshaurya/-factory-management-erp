package com.factoryerp.employee.domain;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import java.time.Instant;
import java.util.UUID;
@Entity @Table(name="employee_qr_codes")
public class EmployeeQrCode {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="employee_id",nullable=false) private Employee employee;
 @Column(name="qr_payload",nullable=false,unique=true,length=36) private String qrPayload;
 @CreationTimestamp @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt;
 @Column(name="revoked_at") private Instant revokedAt;
 protected EmployeeQrCode(){}
 public EmployeeQrCode(Employee employee,String payload){this.employee=employee;this.qrPayload=payload;}
 public void revoke(){this.revokedAt=Instant.now();}
 public UUID getId(){return id;} public Employee getEmployee(){return employee;} public String getQrPayload(){return qrPayload;}
 public Instant getCreatedAt(){return createdAt;} public Instant getRevokedAt(){return revokedAt;} public boolean isActive(){return revokedAt==null;}
}
