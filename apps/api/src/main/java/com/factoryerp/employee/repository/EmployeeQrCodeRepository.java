package com.factoryerp.employee.repository;
import com.factoryerp.employee.domain.EmployeeQrCode;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
public interface EmployeeQrCodeRepository extends JpaRepository<EmployeeQrCode,UUID> {
 List<EmployeeQrCode> findAllByEmployeeIdAndRevokedAtIsNull(UUID employeeId);
 Optional<EmployeeQrCode> findByQrPayloadAndRevokedAtIsNull(String qrPayload);
}
