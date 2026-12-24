package com.factoryerp.production.repository;
import com.factoryerp.production.domain.ProductionReworkRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List; import java.util.UUID;
public interface ProductionReworkRepository extends JpaRepository<ProductionReworkRecord,UUID>{List<ProductionReworkRecord> findByJobCardIdOrderByRecordedAtDesc(UUID jobCardId);}
