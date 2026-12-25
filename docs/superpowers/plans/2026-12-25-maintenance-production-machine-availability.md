# Maintenance-to-Production Machine Availability Implementation Plan

> **For agentic workers:** Use this plan task-by-task. Steps use checkbox syntax.

**Goal:** Prevent Production from recording a stage run on a machine that has an open Maintenance breakdown.

**Architecture:** Maintenance remains the owner of breakdown records and operational-test outcomes. Production consumes a read-only `MaintenanceMachineAvailabilityLookup` contract. Both Maintenance breakdown reporting and Production stage recording acquire the same PostgreSQL transaction-scoped advisory lock for the normalized machine reference, preventing a report/stage race without adding a machine master or new table.

**Tech Stack:** Java 25, Spring Boot 4.2.0, Spring JDBC/JPA, PostgreSQL.

**Spec:** Approved Factory ERP requirements; initial-release roadmap Phase 5 exit (“Machine operational availability for Production”); existing Maintenance rule that only a passing machine test closes a breakdown.

## Global Constraints

- Preserve Maintenance as owner of breakdown lifecycle and Production as owner of stage records.
- No new schema, migration, permission, role grant, or machine master.
- Treat any Maintenance status other than `CLOSED` as blocking.
- Compare machine references case-insensitively after trimming.
- Preserve legacy stage records with no machine reference; only named machines can be checked.
- Do not run CI or tests while the user’s CI usage is deferred.
- All branch commits use `[skip ci]`.

## Review Focus

- A reported, assigned, or in-progress breakdown blocks a stage record.
- A passing machine test closes the breakdown and removes the block.
- A failed machine test leaves the breakdown open and continues blocking.
- Machine references differing only by case/outer whitespace resolve to the same machine.
- Concurrent breakdown reporting and stage recording serialize on the same advisory lock.

---

### Task 1: Define the read-only Maintenance contract

**Files:**
- Create: `apps/api/src/main/java/com/factoryerp/integration/maintenance/MaintenanceMachineAvailabilityLookup.java`
- Test: `apps/api/src/test/java/com/factoryerp/production/service/ProductionMachineAvailabilityTest.java`

- [ ] Define `findBlockingBreakdown(String machineReference)` returning an optional snapshot with breakdown ID, canonical machine reference, status, and report timestamp.
- [ ] Add Production service tests for blocking and non-blocking machine states.

### Task 2: Implement the Maintenance-owned adapter and shared lock

**Files:**
- Create: `apps/api/src/main/java/com/factoryerp/maintenance/integration/MaintenanceMachineAvailabilityAdapter.java`
- Modify: `apps/api/src/main/java/com/factoryerp/maintenance/application/MaintenanceService.java`
- Test: `apps/api/src/test/java/com/factoryerp/maintenance/application/MaintenanceServiceSparePartTest.java`

- [ ] Lock the normalized machine reference before Maintenance creates a breakdown.
- [ ] Adapter acquires the same lock, then reads the earliest non-closed breakdown.
- [ ] Keep the adapter transaction-bound to its caller.

### Task 3: Enforce availability before Production stage recording

**Files:**
- Modify: `apps/api/src/main/java/com/factoryerp/production/service/ProductionService.java`
- Test: `apps/api/src/test/java/com/factoryerp/production/service/ProductionMachineAvailabilityTest.java`

- [ ] Check a nonblank machine reference before writing the stage record.
- [ ] Throw a conflict with the blocking breakdown status and machine reference.
- [ ] Leave WIP, stage history, and audit unchanged when blocked.

### Task 4: Document the contract

**Files:**
- Modify: `docs/integration/cross-module-integration-contracts.md`
- Modify: `docs/handover/maintenance-management.md` (only if present on the branch)

- [ ] Record ownership, blocking rule, advisory-lock serialization, and verification limits.
- [ ] Do not claim tests passed; CI remains deferred.