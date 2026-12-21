# Master Data and Warehouse Foundation Implementation Plan

> **Execution:** Native in-session implementation, task by task. This plan is part of the user's already-authorised request to continue the ERP build; no extra approval is required between approved subfeatures.

**Goal:** Deliver the Admin-controlled master-data foundation needed by Purchases and Warehouse: units of measure, items, item-specific conversions and storage locations.

**Architecture:** Add a focused masterdata package to the existing Spring Boot modular monolith. Persist records with Flyway V2, enforce Admin permissions at the API and audit changes transactionally. Keep Flutter work inside the existing POC and reuse its English/Hindi localization.

**Tech Stack:** Java 25, Spring Boot 4.2.0, Maven, PostgreSQL 19, Flyway, JPA, Jakarta Validation, Flutter 3.50.3 / Dart.

**Spec:** docs/superpowers/specs/2026-12-21-master-data-warehouse-foundation-design.md

## Global Constraints

- Existing Employee & User Management code and migration V1 remain unchanged.
- PostgreSQL remains the central database; Hibernate DDL auto-creation remains disabled.
- Flyway remains disabled by default and is never run against the user's local database.
- Clients communicate only with the secured API.
- ADMIN alone receives master:read and master:write; EMPLOYEE receives neither until a role matrix is approved.
- No hard-delete endpoints or fabricated item/unit/location data.
- No purchase-order, goods-receipt, stock-posting or finished-box-storage behaviour in this increment.

## Review Focus

- Duplicate codes under case/whitespace variation must not create duplicate records.
- Inactive units must not be selected as an active item's base unit or conversion unit.
- A base-unit conversion must always remain exactly one.
- Location cycles must be rejected, including indirect ancestor cycles.
- Deactivation must preserve historical references and reject active dependencies.
- An EMPLOYEE in the Warehouse department must not gain access solely from department assignment.

---

### Task 1: Backend API contract tests (RED first)

**Files:**
- Create: apps/api/src/test/java/com/factoryerp/masterdata/integration/MasterDataIntegrationTest.java

**Interfaces:**
- Consumes: existing Spring Boot API, Admin session and disposable PostgreSQL CI database.
- Produces: executable API tests for units, items, conversions, locations, access control, conflicts and audit history.

- [ ] Write Admin tests for creating/listing/updating units, items, conversions and locations.
- [ ] Write validation tests for duplicate codes, invalid precision, inactive base units, non-positive conversions, base-conversion immutability and location-cycle rejection.
- [ ] Write a negative access test proving an EMPLOYEE session cannot use master-data endpoints.
- [ ] Run CI against the branch and confirm the new tests fail for the expected missing endpoint/schema behaviour.

### Task 2: V2 migration and JPA model

**Files:**
- Create: apps/api/src/main/resources/db/migration/V2__master_data_foundation.sql
- Create: apps/api/src/main/java/com/factoryerp/masterdata/domain/UnitOfMeasure.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/domain/Item.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/domain/ItemUnitConversion.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/domain/StorageLocation.java
- Create: matching repositories under apps/api/src/main/java/com/factoryerp/masterdata/repository/
- Modify: PostgreSql19FlywayMigrationTest.java to assert both versioned migrations.

**Interfaces:**
- UnitOfMeasure: code, name, decimalPlaces, active.
- Item: code, name, category, baseUnit, specificationNotes, active.
- ItemUnitConversion: item, unit, factorToBase; unique item/unit.
- StorageLocation: code, name, locationType, parent, description, active.

- [ ] Add table/constraint assertions for four tables, foreign keys, numeric factor, case-insensitive unique codes and parent hierarchy.
- [ ] Implement V2 without editing/re-running V1.
- [ ] Add master:read and master:write and grant both to ADMIN only.
- [ ] Run disposable PostgreSQL 19 migration CI and verify V1 and V2 apply exactly once.

### Task 3: Business services and Admin API

**Files:**
- Create: apps/api/src/main/java/com/factoryerp/masterdata/service/MasterDataService.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/controller/MasterDataController.java
- Create: apps/api/src/main/java/com/factoryerp/masterdata/controller/MasterDataDtos.java

**Interfaces:**
- listUnits(), createUnit(UnitRequest, UUID actorId), updateUnit(UUID, UnitRequest, UUID actorId).
- listItems(), createItem(ItemRequest, UUID actorId), updateItem(UUID, ItemRequest, UUID actorId).
- listConversions(UUID itemId), addConversion(UUID itemId, ConversionRequest, UUID actorId).
- listLocations(), createLocation(LocationRequest, UUID actorId), updateLocation(UUID, LocationRequest, UUID actorId).

- [ ] Implement code normalisation, field validation, dependency checks, cycle checks and conflict responses.
- [ ] Create the base conversion transactionally and prevent its modification or duplication.
- [ ] Record actor and before/after audit snapshots for create/update/deactivate.
- [ ] Run integration tests and the complete Java/Maven suite.

### Task 4: Flutter POC master-data screens

**Files:**
- Modify: poc/flutter-client/lib/api/erp_models.dart
- Modify: poc/flutter-client/lib/api/erp_api_client.dart
- Create: poc/flutter-client/lib/screens/master_data_pages.dart
- Modify: poc/flutter-client/lib/screens/home_page.dart
- Modify: poc/flutter-client/lib/app_localization.dart
- Create: widget and API tests under poc/flutter-client/test/

**Interfaces:**
- Models and API methods match /api/masters/* JSON contracts.
- Master Data navigation is shown only when the API permission list includes master:read; backend enforcement remains authoritative.
- UI supports units, items, conversions and locations with English/Hindi labels.

- [ ] Add model/API tests before screen code.
- [ ] Build searchable lists and validated create/edit/deactivate forms.
- [ ] Verify bilingual labels and permission-aware navigation.
- [ ] Run Flutter analysis, widget/API tests, Windows debug build and Android debug APK build in CI.

### Task 5: Documentation and handover

**Files:**
- Modify: README.md
- Modify: docs/plans/initial-release-roadmap.md
- Modify: docs/handover/employee-management.md
- Create: docs/handover/master-data-warehouse.md

- [ ] Record Employee Management CI results and remaining production gates accurately.
- [ ] Mark Phase 1 complete at automated POC level and Phase 2 as in progress.
- [ ] Document master-data API contracts, Admin-only access defaults and the next Purchases/Goods Receipt/stock-ledger sequence.
- [ ] Verify branch head, CI runs and Notion checkpoint before reporting status.

---

**Next increment after this foundation:** supplier master and Purchases/PO/Goods Receipt flow; then Warehouse stock ledger, issue/transfer/reservation/stocktake. Do not begin them until this foundation passes its tests. Do not apply Flyway locally or deploy this POC.