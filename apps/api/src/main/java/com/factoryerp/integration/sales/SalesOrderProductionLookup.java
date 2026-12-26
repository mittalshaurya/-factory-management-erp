package com.factoryerp.integration.sales;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Read-only Sales-owned snapshot consumed when Production creates a Job Card.
 * The contract returns the order's currently selected immutable specification
 * version; Production stores the identifiers and a snapshot, not Sales data.
 */
public interface SalesOrderProductionLookup {
    List<ProductionOrderSnapshot> listOrders();
    Optional<ProductionOrderSnapshot> findOrder(UUID salesOrderId);
    Optional<ProductionOrderSnapshot> findOrderForUpdate(UUID salesOrderId);

    record ProductionOrderSnapshot(
            UUID id,
            String salesOrderNumber,
            String customerName,
            UUID boxSpecificationVersionId,
            String specificationCode,
            String specificationName,
            int specificationVersionNumber,
            String specificationSnapshot,
            UUID finishedGoodItemId,
            boolean billOfMaterialsConfigured,
            BigDecimal orderQuantity,
            UUID quantityUnitId,
            String quantityUnitCode,
            LocalDate dueDate,
            String status,
            int revisionNumber) {}
}
