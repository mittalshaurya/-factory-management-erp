package com.factoryerp.production.repository;
import com.factoryerp.production.domain.ProductionBundle;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List; import java.util.UUID;
public interface ProductionBundleRepository extends JpaRepository<ProductionBundle,UUID>{List<ProductionBundle> findByJobCardIdOrderByBundledAtDesc(UUID jobCardId);}
