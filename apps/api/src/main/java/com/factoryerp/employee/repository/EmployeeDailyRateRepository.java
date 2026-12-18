package com.factoryerp.employee.repository;
import com.factoryerp.employee.domain.EmployeeDailyRate;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
public interface EmployeeDailyRateRepository extends JpaRepository<EmployeeDailyRate,UUID> {
 List<EmployeeDailyRate> findAllByEmployeeIdOrderByEffectiveFromAsc(UUID employeeId);
}
