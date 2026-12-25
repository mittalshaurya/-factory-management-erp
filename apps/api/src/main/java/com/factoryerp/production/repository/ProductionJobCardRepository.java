package com.factoryerp.production.repository;
import com.factoryerp.production.domain.ProductionJobCard;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
import java.util.List;
import java.util.UUID;
public interface ProductionJobCardRepository extends JpaRepository<ProductionJobCard,UUID> {
 Optional<ProductionJobCard> findByJobCardNumber(String jobCardNumber);
 List<ProductionJobCard> findAllByStatusInOrderByCreatedAtDesc(List<String> statuses);
}
