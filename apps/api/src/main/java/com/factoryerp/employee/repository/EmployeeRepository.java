package com.factoryerp.employee.repository;
import com.factoryerp.employee.domain.Employee;
import com.factoryerp.employee.domain.EmploymentStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
public interface EmployeeRepository extends JpaRepository<Employee,UUID> {
 long countByEmploymentStatus(EmploymentStatus status);
 List<Employee> findAllByEmploymentStatusOrderByEmployeeCode(EmploymentStatus status);
 List<Employee> findByFullNameContainingIgnoreCaseOrEmployeeCodeContainingIgnoreCaseOrderByEmployeeCode(String name,String employeeCode);
}
