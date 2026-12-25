package com.factoryerp.integration.quality;

import java.time.LocalDate;
import java.util.UUID;

/** Read-only Quality PDI clearance snapshot consumed by Dispatch. */
public interface QualityPdiDispatchLookup {
    DispatchPdiSnapshot getDispatchPdi(UUID reportId);

    record DispatchPdiSnapshot(UUID reportId, String boxResult, String boxSeverity,
                               String vehicleResult, String vehicleSeverity,
                               LocalDate dispatchDate, String truckNumber) {}
}
