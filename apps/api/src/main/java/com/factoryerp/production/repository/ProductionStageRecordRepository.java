package com.factoryerp.production.repository;
import com.factoryerp.production.domain.ProductionStage;
import com.factoryerp.production.domain.ProductionStageRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
import java.time.LocalDate;
public interface ProductionStageRecordRepository extends JpaRepository<ProductionStageRecord,UUID> {
 List<ProductionStageRecord> findByJobCardIdOrderByOperationDateAsc(UUID jobCardId);
 boolean existsByJobCardIdAndStage(UUID jobCardId, ProductionStage stage);
 List<ProductionStageRecord> findByOperationDateOrderByStageAscMachineReferenceAsc(LocalDate operationDate);
}
