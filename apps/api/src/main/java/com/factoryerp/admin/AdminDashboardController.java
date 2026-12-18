package com.factoryerp.admin;

import com.factoryerp.employee.repository.AttendanceRecordRepository;
import com.factoryerp.common.FactoryBusinessDate;
import com.factoryerp.employee.domain.AttendanceStatus;
import com.factoryerp.employee.domain.EmploymentStatus;
import com.factoryerp.employee.repository.EmployeeRepository;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.EnumMap;
import java.util.Map;

@RestController
@RequestMapping("/api/admin/dashboard")
@PreAuthorize("hasAuthority('employee:read')")
public class AdminDashboardController {
    private final EmployeeRepository employees;
    private final UserAccountRepository accounts;
    private final AttendanceRecordRepository attendance;

    public AdminDashboardController(EmployeeRepository employees, UserAccountRepository accounts,
                                    AttendanceRecordRepository attendance) {
        this.employees = employees;
        this.accounts = accounts;
        this.attendance = attendance;
    }

    @GetMapping("/summary")
    public DashboardSummary summary() {
        LocalDate today = FactoryBusinessDate.today();
        Map<AttendanceStatus, Long> todayAttendance = new EnumMap<>(AttendanceStatus.class);
        for (AttendanceStatus status : AttendanceStatus.values()) {
            todayAttendance.put(status, attendance.countByAttendanceDateAndStatus(today, status));
        }
        return new DashboardSummary(today, YearMonth.from(today),
                employees.countByEmploymentStatus(EmploymentStatus.ACTIVE),
                employees.countByEmploymentStatus(EmploymentStatus.ARCHIVED),
                accounts.countByEnabledTrue(), Map.copyOf(todayAttendance));
    }

    public record DashboardSummary(LocalDate asOfDate, YearMonth currentMonth,
                                   long activeEmployees, long archivedEmployees,
                                   long enabledAccounts, Map<AttendanceStatus, Long> attendanceToday) {}
}
