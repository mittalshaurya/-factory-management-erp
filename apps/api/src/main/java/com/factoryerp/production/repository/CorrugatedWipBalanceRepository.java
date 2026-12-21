package com.factoryerp.production.repository;
import com.factoryerp.production.domain.CorrugatedWipBalance;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.Optional;
import java.util.UUID;
public interface CorrugatedWipBalanceRepository extends JpaRepository<CorrugatedWipBalance,UUID> {
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 @Query("select b from CorrugatedWipBalance b where b.jobCardId=:jobId")
 Optional<CorrugatedWipBalance> findLocked(@Param("jobId") UUID jobId);
}
