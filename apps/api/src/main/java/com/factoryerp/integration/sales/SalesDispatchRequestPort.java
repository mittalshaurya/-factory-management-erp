package com.factoryerp.integration.sales;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Sales-owned dispatch request lookup and handoff recorder used by Dispatch. */
public interface SalesDispatchRequestPort {
    List<DispatchRequestSnapshot> listAssignedRequests();
    Optional<DispatchRequestSnapshot> findRequest(UUID requestId);
    Optional<DispatchRequestSnapshot> lockRequestByReferenceForDispatchMutation(String requestReference);
    void recordDispatchQuantityAmended(UUID requestId, UUID dispatchShipmentId,
            BigDecimal previousQuantity, BigDecimal revisedQuantity, String reason, UUID actorId);
    void recordDispatchCreated(UUID requestId, UUID dispatchShipmentId, String dispatchReference, UUID actorId);
    void recordDispatchCancelled(UUID requestId, String cancellationReference, String reason, UUID actorId);

    record DispatchRequestSnapshot(
            UUID id,
            String requestReference,
            UUID salesOrderId,
            String salesOrderNumber,
            String customerReference,
            String customerName,
            String productReference,
            UUID boxSpecificationVersionId,
            BigDecimal orderQuantity,
            BigDecimal plannedShipmentQuantity,
            String quantityUnitCode,
            String status,
            UUID dispatchShipmentId,
            String dispatchReference) {}
}
