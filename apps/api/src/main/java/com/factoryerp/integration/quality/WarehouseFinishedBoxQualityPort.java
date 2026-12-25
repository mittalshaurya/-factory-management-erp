package com.factoryerp.integration.quality;

import java.util.UUID;

/**
 * Internal command boundary: Quality owns the inspection decision; Warehouse owns
 * the finished-box stock state and posts the stock movement only after approval.
 */
public interface WarehouseFinishedBoxQualityPort {
    void recordDisposition(UUID boxId, UUID qualityDecisionReference,
                           FinishedBoxQualityDisposition disposition, UUID inspectorAccountId);
}
