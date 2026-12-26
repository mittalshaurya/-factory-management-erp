package com.factoryerp.masterdata.integration;

import com.factoryerp.integration.masterdata.MachineRegistryLookup;
import com.factoryerp.masterdata.domain.Machine;
import com.factoryerp.masterdata.repository.MachineRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Master Data-owned read adapter; consuming modules never mutate machine master records. */
@Service
public class MasterDataMachineRegistryAdapter implements MachineRegistryLookup {
    private final MachineRepository machines;

    public MasterDataMachineRegistryAdapter(MachineRepository machines) {
        this.machines = machines;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<MachineSnapshot> findById(UUID machineId) {
        return machines.findById(machineId).map(this::snapshot);
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<MachineSnapshot> findByMachineCode(String machineCode) {
        if (machineCode == null || machineCode.isBlank()) return Optional.empty();
        return machines.findByMachineCodeIgnoreCase(machineCode.trim()).map(this::snapshot);
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<MachineSnapshot> findByQrPayload(String qrPayload) {
        if (qrPayload == null || qrPayload.isBlank()) return Optional.empty();
        return machines.findByQrPayload(qrPayload.trim()).map(this::snapshot);
    }

    @Override
    @Transactional(readOnly = true)
    public List<MachineSnapshot> listActive() {
        return machines.findAllByActiveTrueOrderByMachineCodeAsc().stream().map(this::snapshot).toList();
    }

    private MachineSnapshot snapshot(Machine machine) {
        return new MachineSnapshot(machine.getId(), machine.getMachineCode(), machine.getName(),
                machine.getMachineType(), machine.getManufacturer(), machine.getModelNumber(),
                machine.getSerialNumber(), machine.getSpecificationNotes(), machine.getInstallationDate(),
                machine.getLocationDescription(), machine.isActive(), machine.getQrPayload(),
                machine.getCreatedAt(), machine.getUpdatedAt());
    }
}
