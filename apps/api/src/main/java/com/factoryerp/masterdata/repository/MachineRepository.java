package com.factoryerp.masterdata.repository;

import com.factoryerp.masterdata.domain.Machine;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MachineRepository extends JpaRepository<Machine, UUID> {
    Optional<Machine> findByMachineCodeIgnoreCase(String machineCode);
    Optional<Machine> findByQrPayload(String qrPayload);
    List<Machine> findAllByOrderByMachineCodeAsc();
    List<Machine> findAllByActiveTrueOrderByMachineCodeAsc();

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select machine from Machine machine where machine.id = :id")
    Optional<Machine> findByIdForUpdate(@Param("id") UUID id);
}
