package com.factoryerp.integration.masterdata;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Read-only Master Data contract consumed by Maintenance and other modules. */
public interface MachineRegistryLookup {
    Optional<MachineSnapshot> findById(UUID machineId);
    Optional<MachineSnapshot> findByMachineCode(String machineCode);
    Optional<MachineSnapshot> findByQrPayload(String qrPayload);
    List<MachineSnapshot> listActive();

    record MachineSnapshot(
            UUID id,
            String machineCode,
            String name,
            String machineType,
            String manufacturer,
            String modelNumber,
            String serialNumber,
            String specificationNotes,
            LocalDate installationDate,
            String locationDescription,
            boolean active,
            String qrPayload,
            Instant createdAt,
            Instant updatedAt) {}
}
