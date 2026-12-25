package com.factoryerp.integration.sales;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

/** Sales-owned return snapshot consumed by Warehouse; findReturn locks the Sales return during receipt posting. */
public interface SalesCustomerReturnLookup {
    Optional<SalesCustomerReturnSnapshot> findReturn(UUID salesCustomerReturnId);
    java.util.List<SalesCustomerReturnSnapshot> listReportedReturns();

    record SalesCustomerReturnSnapshot(UUID id, String returnReference, UUID dispatchShipmentId, BigDecimal requestedQuantity) {}
}
