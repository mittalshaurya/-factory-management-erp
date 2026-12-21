package com.factoryerp.production.repository;
import com.factoryerp.production.domain.CorrugatedWipMovement;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
public interface CorrugatedWipMovementRepository extends JpaRepository<CorrugatedWipMovement,UUID> {
 List<CorrugatedWipMovement> findByJobCardIdOrderByOccurredAtDesc(UUID jobCardId);
 boolean existsByReversalOfMovementId(UUID movementId);
 List<CorrugatedWipMovement> findByJobCardIdAndMovementType(UUID jobCardId,String movementType);
}
