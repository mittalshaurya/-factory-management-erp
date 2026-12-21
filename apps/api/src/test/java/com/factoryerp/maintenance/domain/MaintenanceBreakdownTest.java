package com.factoryerp.maintenance.domain;

import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.time.Instant;

import static org.junit.jupiter.api.Assertions.*;

class MaintenanceBreakdownTest {
    private static final Instant REPORTED_AT = Instant.parse("2026-12-21T04:00:00Z");
    private static final Instant ASSIGNED_AT = REPORTED_AT.plusSeconds(300);
    private static final Instant STARTED_AT = ASSIGNED_AT.plusSeconds(600);
    private static final Instant TESTED_AT = STARTED_AT.plusSeconds(7_200);

    private MaintenanceBreakdown reported() {
        return MaintenanceBreakdown.report(
                "MACHINE-EXT-001", "Motor stopped unexpectedly", "EMP-OP-01", REPORTED_AT);
    }

    private MaintenanceBreakdown inProgress() {
        return reported()
                .assignTechnician("EMP-TECH-02", "EMP-SUPERVISOR-01", ASSIGNED_AT)
                .startRepair("EMP-TECH-02", STARTED_AT);
    }

    @Test
    void followsApprovedBreakdownLifecycleAndClosesOnlyAfterPassingTest() {
        MaintenanceBreakdown closed = inProgress()
                .recordMachineTest("EMP-TECH-02", true, "Machine tested and operational", TESTED_AT);

        assertEquals(BreakdownStatus.CLOSED, closed.status());
        assertEquals(TESTED_AT, closed.closedAt());
        assertEquals(Duration.between(REPORTED_AT, TESTED_AT), closed.downtimeAt(TESTED_AT));
        assertEquals(BreakdownEventType.MACHINE_TEST_PASSED,
                closed.events().get(closed.events().size() - 1).type());
    }

    @Test
    void failedMachineTestKeepsBreakdownOpenAndAllowsRetest() {
        MaintenanceBreakdown stillOpen = inProgress()
                .recordMachineTest("EMP-TECH-02", false, "Excess vibration remains", TESTED_AT);

        assertEquals(BreakdownStatus.IN_PROGRESS, stillOpen.status());
        assertNull(stillOpen.closedAt());

        MaintenanceBreakdown closed = stillOpen.recordMachineTest(
                "EMP-TECH-02", true, "Retest passed", TESTED_AT.plusSeconds(900));
        assertEquals(BreakdownStatus.CLOSED, closed.status());
        assertEquals(5, closed.events().size());
    }

    @Test
    void cannotStartRepairBeforeTechnicianIsAssigned() {
        assertThrows(IllegalStateException.class,
                () -> reported().startRepair("EMP-TECH-02", STARTED_AT));
    }

    @Test
    void onlyAssignedTechnicianMayStartRepairOrRecordTest() {
        MaintenanceBreakdown assigned = reported()
                .assignTechnician("EMP-TECH-02", "EMP-SUPERVISOR-01", ASSIGNED_AT);

        assertThrows(IllegalStateException.class,
                () -> assigned.startRepair("EMP-TECH-OTHER", STARTED_AT));
        assertThrows(IllegalStateException.class,
                () -> inProgress().recordMachineTest("EMP-TECH-OTHER", true, "", TESTED_AT));
    }

    @Test
    void cannotCloseWithoutMachineTest() {
        assertThrows(IllegalStateException.class,
                () -> reported()
                        .assignTechnician("EMP-TECH-02", "EMP-SUPERVISOR-01", ASSIGNED_AT)
                        .startRepair("EMP-TECH-02", STARTED_AT)
                        .recordMachineTest("EMP-TECH-02", true, "", STARTED_AT.minusSeconds(1)));
    }

    @Test
    void eventHistoryIsImmutableAndOrdered() {
        MaintenanceBreakdown assigned = reported()
                .assignTechnician("EMP-TECH-02", "EMP-SUPERVISOR-01", ASSIGNED_AT);

        assertThrows(UnsupportedOperationException.class,
                () -> assigned.events().clear());
        assertEquals(BreakdownEventType.REPORTED, assigned.events().get(0).type());
        assertEquals(BreakdownEventType.TECHNICIAN_ASSIGNED, assigned.events().get(1).type());
    }

    @Test
    void rejectsOutOfOrderEventsAndMutationsAfterClosure() {
        MaintenanceBreakdown assigned = reported()
                .assignTechnician("EMP-TECH-02", "EMP-SUPERVISOR-01", ASSIGNED_AT);
        assertThrows(IllegalArgumentException.class,
                () -> assigned.startRepair("EMP-TECH-02", REPORTED_AT));

        MaintenanceBreakdown closed = inProgress()
                .recordMachineTest("EMP-TECH-02", true, "", TESTED_AT);
        assertThrows(IllegalStateException.class,
                () -> closed.assignTechnician("EMP-TECH-03", "EMP-SUPERVISOR-01", TESTED_AT.plusSeconds(1)));
        assertThrows(IllegalArgumentException.class,
                () -> closed.downtimeAt(REPORTED_AT.minusSeconds(1)));
    }

    @Test
    void rejectsMissingMachineReporterAndDescription() {
        assertAll(
                () -> assertThrows(IllegalArgumentException.class,
                        () -> MaintenanceBreakdown.report("", "Issue", "EMP-OP-01", REPORTED_AT)),
                () -> assertThrows(IllegalArgumentException.class,
                        () -> MaintenanceBreakdown.report("MACHINE-01", "Issue", " ", REPORTED_AT)),
                () -> assertThrows(IllegalArgumentException.class,
                        () -> MaintenanceBreakdown.report("MACHINE-01", " ", "EMP-OP-01", REPORTED_AT))
        );
    }
}
