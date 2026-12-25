package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStockMovement;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

public interface WarehouseStockMovementRepository extends JpaRepository<WarehouseStockMovement, UUID> {
    @Query(value = """
            SELECT COALESCE(SUM(CASE WHEN destination_location_id = :locationId THEN quantity ELSE 0 END), 0)
                 - COALESCE(SUM(CASE WHEN source_location_id = :locationId THEN quantity ELSE 0 END), 0)
            FROM warehouse_stock_movements
            WHERE item_id = :itemId
            """, nativeQuery = true)
    BigDecimal calculateLocationOnHand(@Param("itemId") UUID itemId, @Param("locationId") UUID locationId);

    @Query(value = """
            SELECT COALESCE(SUM(CASE WHEN destination_location_id = :locationId THEN quantity ELSE 0 END), 0)
                 - COALESCE(SUM(CASE WHEN source_location_id = :locationId THEN quantity ELSE 0 END), 0)
            FROM warehouse_stock_movements
            WHERE item_id = :itemId AND reel_id = :reelId
              AND (source_location_id = :locationId OR destination_location_id = :locationId)
            """, nativeQuery = true)
    BigDecimal calculateReelOnHand(@Param("itemId") UUID itemId, @Param("locationId") UUID locationId,
                                   @Param("reelId") UUID reelId);
    List<WarehouseStockMovement> findAllByItem_IdOrderByOccurredAtDesc(UUID itemId);
    java.util.Optional<WarehouseStockMovement> findByIdempotencyKey(String idempotencyKey);
    java.util.Optional<WarehouseStockMovement> findByReversalOf_Id(UUID movementId);
    List<WarehouseStockMovement> findAllBySourceSystemAndSourceRecordIdOrderByOccurredAtDesc(String sourceSystem, UUID sourceRecordId);
}
