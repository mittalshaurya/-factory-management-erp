package com.factoryerp.employee.domain;
import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
@Entity @Table(name="attendance_records",uniqueConstraints=@UniqueConstraint(name="uq_attendance_employee_date",columnNames={"employee_id","attendance_date"}))
public class AttendanceRecord {
 @Id @GeneratedValue(strategy=GenerationType.UUID) private UUID id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="employee_id",nullable=false) private Employee employee;
 @Column(name="attendance_date",nullable=false) private LocalDate attendanceDate;
 @Enumerated(EnumType.STRING) @Column(nullable=false,length=20) private AttendanceStatus status;
 @Column(length=500) private String note;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="recorded_by",nullable=false) private UserAccount recordedBy;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(name="updated_by",nullable=false) private UserAccount updatedBy;
 @CreationTimestamp @Column(name="created_at",nullable=false,updatable=false) private Instant createdAt;
 @UpdateTimestamp @Column(name="updated_at",nullable=false) private Instant updatedAt;
 protected AttendanceRecord(){}
 public AttendanceRecord(Employee employee,LocalDate date,AttendanceStatus status,String note,UserAccount actor){
  this.employee=employee;this.attendanceDate=date;update(status,note,actor);
 }
 public void update(AttendanceStatus status,String note,UserAccount actor){
  this.status=status;this.note=note==null?null:note.trim();this.updatedBy=actor;if(this.recordedBy==null)this.recordedBy=actor;
 }
 public UUID getId(){return id;} public Employee getEmployee(){return employee;} public LocalDate getAttendanceDate(){return attendanceDate;}
 public AttendanceStatus getStatus(){return status;} public String getNote(){return note;} public UserAccount getRecordedBy(){return recordedBy;}
 public UserAccount getUpdatedBy(){return updatedBy;}
}
