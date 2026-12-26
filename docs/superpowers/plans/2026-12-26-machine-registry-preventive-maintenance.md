# Machine Registry and Preventive Maintenance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Add a Master Data-owned permanent machine identity/QR registry and Maintenance-owned schedules, inspections and history, integrated with Production's machine-availability gate.

**Architecture:** Master Data owns machine master fields and immutable opaque QR payloads. Maintenance references machines by nullable UUID while preserving legacy text references, and owns preventive schedules and immutable inspection history. Production continues using the Maintenance read-only availability port.

**Tech Stack:** Existing Java 25/Spring Boot API, PostgreSQL/Flyway, JPA/JdbcTemplate, existing role/permission model, Flutter POC (Windows + Android), existing qr_flutter, printing and mobile_scanner dependencies.

**Spec:** docs/superpowers/specs/2026-12-26-machine-registry-preventive-maintenance-design.md

## Global Constraints

- One central database; clients communicate only through the secured backend API.
- Factory users must continue operating on the local factory network during internet outages.
- Keep Master Data, Maintenance, Warehouse and Production ownership boundaries.
- Existing Admin-only master:read/master:write grants remain unchanged.
- Existing Maintenance technician grants remain maintenance:read and maintenance:work; add only the Admin-only schedule permission.
- Never infer machine identity from legacy free-text references; preserve legacy rows with NULL machine_id.
- Machine code and opaque QR payload are immutable after creation; deactivate instead of delete.
- Warehouse remains authoritative for spare-part balances and immutable stock movements.
- Do not run tests/builds/CI while the user's CI-credit deferral remains active; add test source and report verification as deferred.
- Do not apply Flyway migrations to any database, merge or deploy.

## Review Focus

- Concurrent creation of the same case-insensitive machine code or QR payload must not create duplicates.
- Deactivated machines must not be used for new breakdown reporting or Production stage recording, while their history remains readable.
- A failed inspection on one schedule must continue blocking Production until a later PASS for that same schedule; another schedule's PASS must not clear it.
- Legacy text-only breakdowns and Production machine references must continue to work without guessed backfill.
- A QR payload must not expose machine information without an authenticated account holding Maintenance read permission.

---

### Task 1: Machine registry persistence and Master Data API

**Files:**
- Create: apps/api/src/main/java/com/factoryerp/masterdata/domain/Machine.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/repository/MachineRepository.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/service/MachineRegistryService.java
- Create: apps/api/src/main/java/com/factoryerp/integration/masterdata/MachineRegistryLookup.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/integration/MasterDataMachineRegistryAdapter.java
- Modify: apps/api/src/main/java/com/factoryerp/masterdata/controller/MasterDataController.java
- Create: apps/api/src/main/resources/db/migration/V28__master_machine_registry_and_maintenance_schedules.sql
- Test: apps/api/src/test/java/com/factoryerp/masterdata/integration/MachineRegistryIntegrationTest.java
- Test: apps/api/src/test/java/com/factoryerp/maintenance/migration/MachineRegistryMigrationTest.java

**Interfaces:**
- Produces MachineRegistryLookup.findById(UUID), findByQrPayload(String), listActive(), and MachineSnapshot(id, machineCode, name, machineType, manufacturer, modelNumber, serialNumber, specificationNotes, installationDate, locationDescription, active, qrPayload).
- Master Data API: GET/POST /api/masters/machines, PUT /api/masters/machines/{id}.
- Machine create generates an opaque random UUID QR payload. Update cannot change machineCode or qrPayload.

- [x] Add integration coverage for Admin create/list/update, duplicate case-insensitive code, immutable code/QR, and non-Admin 403. No delete endpoint exists; machine records are deactivated instead.
- [x] Add migration assertions for tables, constraints, indexes, FK and Admin-only permission grants.
- [x] Implement V28 Master Data machine table and Maintenance schedule/inspection tables with additive FKs; keep legacy machine_id nullable.
- [x] Implement Machine JPA entity/repository/service, audited mutations and the read-only lookup adapter.
- [x] Add Master Data controller endpoints using existing permissions.
- [x] Record the tests as added but unrun due the explicit CI-credit deferral.

### Task 2: Maintenance machine linkage, schedules, inspections and Production safety gate

**Files:**
- Modify: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenanceBreakdownRecord.java
- Modify: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenanceBreakdownRepository.java
- Create: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenancePreventiveSchedule.java
- Create: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenancePreventiveInspection.java
- Create: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenancePreventiveScheduleRepository.java
- Create: apps/api/src/main/java/com/factoryerp/maintenance/persistence/MaintenancePreventiveInspectionRepository.java
- Create: apps/api/src/main/java/com/factoryerp/integration/maintenance/MaintenanceMachineDirectoryPort.java
- Create: apps/api/src/main/java/com/factoryerp/maintenance/integration/MaintenanceMachineDirectoryAdapter.java
- Modify: apps/api/src/main/java/com/factoryerp/maintenance/application/MaintenanceService.java
- Modify: apps/api/src/main/java/com/factoryerp/maintenance/api/MaintenanceController.java
- Modify: apps/api/src/main/java/com/factoryerp/maintenance/integration/MaintenanceMachineAvailabilityAdapter.java
- Modify: apps/api/src/main/java/com/factoryerp/production/service/ProductionService.java
- Test: apps/api/src/test/java/com/factoryerp/maintenance/application/MaintenanceMachineRegistryServiceTest.java
- Test: Production availability scenarios in apps/api/src/test/java/com/factoryerp/masterdata/integration/MachineRegistryIntegrationTest.java

**Interfaces:**
- Consumes Task 1 MachineRegistryLookup.
- Maintenance directory endpoint: GET /api/maintenance/machines, GET /api/maintenance/machines/qr/{payload}.
- Schedule endpoints: GET/POST /api/maintenance/machines/{id}/schedules, PUT /api/maintenance/schedules/{id}.
- Inspection endpoint: POST /api/maintenance/schedules/{id}/inspections.
- New maintenance:schedule:manage is granted only to ADMIN. Inspection uses existing maintenance:work.
- A PASS advances next_due_date by interval_days using the factory calendar date (Asia/Kolkata). FAIL leaves it due and blocks Production until a later PASS for the same schedule.

- [x] Add integration/service coverage for registered-machine linkage, legacy text-only reporting, inactive-machine rejection, Admin-only schedule access, technician inspection recording, immutable inspection history, and PASS/FAIL due-date behaviour.
- [x] Add Production availability integration coverage for inactive registered machines, unresolved failed inspection, same-schedule PASS resolution, open breakdowns and unregistered legacy references.
- [x] Implement machine directory and QR resolution with authenticated Maintenance read permission.
- [x] Link new breakdowns to machine_id while preserving machine_reference snapshots and all existing legacy rows.
- [x] Implement schedule creation/update and immutable inspection records with audit events.
- [x] Extend Production availability lookup so inactive registered machines and unresolved failed inspections block stage recording; preserve existing breakdown lock/serialization. Maintenance now reads machine identity through the Master Data-owned lookup port rather than querying Master Data tables directly.
- [x] Record the tests as added but unrun due the explicit CI-credit deferral.

### Task 3: Flutter Master Data and Maintenance machine workflows

**Files:**
- Modify: poc/flutter-client/lib/api/erp_api_client.dart
- Modify: poc/flutter-client/lib/api/erp_models.dart
- Modify: poc/flutter-client/lib/screens/master_data_pages.dart
- Modify: poc/flutter-client/lib/screens/maintenance_pages.dart
- Modify: poc/flutter-client/lib/app_localization.dart
- Test: poc/flutter-client/test/machine_registry_widget_test.dart

**Interfaces:**
- Master Data machine model mirrors MachineSnapshot.
- Maintenance QR lookup returns machine details plus bounded breakdown, schedule and inspection summaries.
- Admin-only machine edit controls use existing master:write; Maintenance directory uses maintenance:read; schedule controls use maintenance:schedule:manage; inspection controls use maintenance:work.

- [x] Add model parsing and API methods for machine CRUD, directory/QR lookup, schedules and inspections.
- [x] Add a Machines tab to Master Data with create/edit/deactivate and permanent QR display/print.
- [x] Add a Maintenance machine directory and QR lookup. Use existing Android camera scanner on Android and QR payload text input for Windows USB keyboard-wedge scanners.
- [x] Display machine master data, breakdown/repair history, Warehouse-linked spare-part usage, schedules and inspection results. Spare-part movements are fetched from Warehouse per breakdown; Warehouse remains authoritative.
- [x] Add Admin schedule management and technician inspection recording UI.
- [x] Add English/Hindi labels and widget tests for permission visibility and QR result rendering.
- [x] Record Flutter tests/analyze/build as deferred, not passed.

### Task 4: Documentation and durable project checkpoint

**Files:**
- Modify: docs/handover/master-data-warehouse.md
- Modify: docs/handover/maintenance-management.md
- Modify: docs/integration/cross-module-integration-contracts.md
- Modify: canonical Notion page 4300e353-0bda-81fc-8351-df687153e3aa

- [x] Document module ownership, V28 migration, QR permanence, permission gates, schedule/inspection semantics and legacy compatibility.
- [x] Add Maintenance-owned active-machine, due/overdue schedule, unresolved failed inspection and recent inspection outcome aggregates to the consolidated Admin/CEO dashboard through a read-only port.
- [x] Record binary photo/document storage as an open design gate; do not represent metadata as uploaded content.
- [x] Re-read the canonical Notion page before the write and verify the exact updated checkpoint afterwards.
- [x] Verify the source branch head and confirm no tests, migrations, merges or deployments were performed.

## Completion boundary

The source increment is implementation-complete only after Tasks 1–4 are present. It remains unverified until backend PostgreSQL/Flyway integration tests, Flutter analyze/widget tests and supported builds run after CI capacity returns. Binary photo/document upload remains explicitly outside this increment pending a storage decision. No migration is applied and no PR is merged by this plan.
