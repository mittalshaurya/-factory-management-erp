package com.factoryerp.integration.warehouse;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Warehouse-owned receipt and stock disposition contract for physically returned customer boxes. */
public interface WarehouseCustomerReturnPort {
    List<CustomerReturnReceipt> receive(UUID salesCustomerReturnId, UUID dispatchShipmentId,
            List<String> boxCodes, UUID actorId);
    Optional<CustomerReturnSnapshot> findReceipt(UUID receiptId);
    List<CustomerReturnSnapshot> listPendingQuality();
    List<CustomerReturnReceipt> listForReturn(UUID salesCustomerReturnId);
    ReturnReceiptSummary getSummary(UUID salesCustomerReturnId);
    void recordQualityDisposition(UUID receiptId, UUID qualityDecisionId,
            CustomerReturnQualityDisposition disposition, UUID inspectorAccountId);

    enum CustomerReturnQualityDisposition { APPROVED, HELD, REJECTED }

    record ReturnReceiptSummary(long receivedBoxCount, long pendingQualityCount,
            long qualityApprovedCount, long qualityRejectedCount) {}

    record CustomerReturnReceipt(UUID id, UUID salesCustomerReturnId, UUID dispatchShipmentId,
            UUID originalFinishedBoxId, String originalBoxCode, UUID itemId, UUID locationId,
            String receiptStatus, UUID stockMovementId, UUID returnedFinishedBoxId, String returnedBoxCode) {}

    record CustomerReturnSnapshot(UUID id, UUID salesCustomerReturnId, UUID dispatchShipmentId,
            UUID originalFinishedBoxId, String originalBoxCode, UUID itemId, String itemCode,
            String itemName, UUID locationId, String locationCode, String receiptStatus) {}
}
