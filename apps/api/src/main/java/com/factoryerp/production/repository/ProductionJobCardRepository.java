package com.factoryerp.production.repository;
import com.factoryerp.production.domain.ProductionJobCard;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import java.util.List;
import java.util.UUID;
public interface ProductionJobCardRepository extends JpaRepository<ProductionJobCard,UUID> {
 Optional<ProductionJobCard> findByJobCardNumber(String jobCardNumber);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 @Query("select j from ProductionJobCard j where j.id = :id")
 Optional<ProductionJobCard> findByIdForUpdate(@Param("id") UUID id);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 @Query("select j from ProductionJobCard j where j.jobCardNumber = :jobCardNumber")
 Optional<ProductionJobCard> findByJobCardNumberForUpdate(@Param("jobCardNumber") String jobCardNumber);
 List<ProductionJobCard> findAllByStatusInOrderByCreatedAtDesc(List<String> statuses);
 List<ProductionJobCard> findAllBySalesOrderId(UUID salesOrderId);
 List<ProductionJobCard> findAllBySalesOrderReferenceIgnoreCaseAndSalesOrderIdIsNull(String salesOrderReference);
}
