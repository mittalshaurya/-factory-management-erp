package com.factoryerp.warehouse.repository;

import com.factoryerp.warehouse.domain.WarehouseStockReservation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.math.BigDecimal;
import java.util.UUID;

public interface WarehouseStockReservationRepository extends JpaRepository<WarehouseStockReservation, UUID> {
    @Query(value = """
            SELECT COALESCE(SUM(quantity), 0)
            FROM warehouse_stock_reservations
            WHERE item_id = :itemId AND location_id = :locationId AND status = 'ACTIVE'
            """, nativeQuery = true)
    BigDecimal calculateReserved(@Param("itemId") UUID itemId, @Param("locationId") UUID locationId);
}
