package com.factoryerp.employee.repository;
import com.factoryerp.employee.domain.AttendanceRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord,UUID> {
 boolean existsByEmployeeIdAndAttendanceDate(UUID employeeId,LocalDate attendanceDate);
 long countByAttendanceDateAndStatus(LocalDate attendanceDate,com.factoryerp.employee.domain.AttendanceStatus status);
 List<AttendanceRecord> findAllByAttendanceDateBetweenOrderByAttendanceDate(LocalDate start,LocalDate end);
 List<AttendanceRecord> findAllByEmployeeIdAndAttendanceDateBetweenOrderByAttendanceDate(UUID employeeId,LocalDate start,LocalDate end);
}
