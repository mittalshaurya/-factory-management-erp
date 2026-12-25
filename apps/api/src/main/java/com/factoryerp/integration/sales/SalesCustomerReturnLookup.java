package com.factoryerp.integration.sales;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/** Read-only Sales-owned snapshot consumed by Warehouse when receiving a reported return. */
public interface SalesCustomerReturnLookup {
    Optional<SalesCustomerReturnSnapshot> findReturn(UUID salesCustomerReturnId);
    java.util.List<SalesCustomerReturnSnapshot> listReportedReturns();

    record SalesCustomerReturnSnapshot(UUID id, UUID dispatchShipmentId, BigDecimal requestedQuantity) {}
}
