package com.factoryerp.employee.repository;
import com.factoryerp.employee.domain.Department;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
import java.util.UUID;
public interface DepartmentRepository extends JpaRepository<Department,UUID> { Optional<Department> findByCodeAndActiveTrue(String code);
 java.util.List<Department> findAllByActiveTrueOrderByName(); }
