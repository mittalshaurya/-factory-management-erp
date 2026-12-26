package com.factoryerp.integration.production;

import java.util.UUID;

/** Sales notifies Production when an immutable Sales Order amendment is committed. */
public interface ProductionSalesOrderChangePort {
    void markSalesOrderAmended(UUID salesOrderId, String previousOrderNumber, String currentOrderNumber,
                              int revisionNumber, java.math.BigDecimal amendedOrderQuantity, String changeReason, UUID actorId);
}
