package com.factoryerp.dispatch.integration;

import com.factoryerp.common.ConflictException;
import com.factoryerp.dispatch.service.DispatchShipmentService;
import com.factoryerp.integration.dispatch.DispatchSalesRequestCancellationPort;
import com.factoryerp.integration.sales.SalesDispatchRequestPort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/** Dispatch-owned cancellation adapter; invokes the existing Warehouse release and Dispatch cancellation policy. */
@Service
public class DispatchSalesRequestCancellationAdapter implements DispatchSalesRequestCancellationPort {
    private final SalesDispatchRequestPort salesRequests;
    private final DispatchShipmentService dispatch;

    public DispatchSalesRequestCancellationAdapter(SalesDispatchRequestPort salesRequests,
                                                   DispatchShipmentService dispatch) {
        this.salesRequests = salesRequests;
        this.dispatch = dispatch;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public void cancelShipmentForSalesRequest(java.util.UUID requestId, String cancellationReference,
            String reason, java.util.UUID actorId, String actorRole) {
        var request = salesRequests.findRequest(requestId)
                .orElseThrow(() -> new ConflictException("Sales Dispatch Request was not found."));
        if (!"DISPATCH_CREATED".equals(request.status()) || request.dispatchShipmentId() == null) {
            throw new ConflictException("The Sales Dispatch Request has no active Dispatch shipment to cancel.");
        }
        dispatch.cancel(request.dispatchShipmentId(),
                new DispatchShipmentService.CancelShipment(cancellationReference, null, reason),
                actorId, actorRole);
    }
}
