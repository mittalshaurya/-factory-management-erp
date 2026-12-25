package com.factoryerp.integration.production;

import java.util.UUID;

/** Sales notifies Production when an immutable Sales Order amendment is committed. */
public interface ProductionSalesOrderChangePort {
    void markSalesOrderAmended(UUID salesOrderId, int revisionNumber, String changeReason, UUID actorId);
}
