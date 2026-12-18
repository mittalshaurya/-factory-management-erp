package com.factoryerp.security;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
import java.util.UUID;
public interface UserAccountRepository extends JpaRepository<UserAccount,UUID> {
 @EntityGraph(attributePaths={"role","role.permissions","employee"}) Optional<UserAccount> findByUsernameIgnoreCase(String username);
 Optional<UserAccount> findByEmployeeId(UUID employeeId);
 boolean existsByUsernameIgnoreCase(String username);
 boolean existsByRoleCode(String roleCode);
 long countByEnabledTrue();
 long countByRoleCodeAndEnabledTrue(String roleCode);
}
