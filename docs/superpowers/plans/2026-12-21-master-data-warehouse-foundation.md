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

- [x] Write Admin tests for the critical create/list/update, conversion and location paths.
- [x] Write rejection tests for duplicate codes, invalid precision, inactive base units, non-positive conversions, base-unit change protection, in-use deactivation and ancestor-cycle rejection.
- [x] Write a negative access test proving an EMPLOYEE session cannot use master-data endpoints.
- [x] Run the RED test (authenticated Admin receives 404 before the endpoint exists), then GREEN on disposable PostgreSQL CI.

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

- [x] Add table/constraint assertions for four tables, foreign keys, numeric factor, case-insensitive unique codes and parent hierarchy.
- [x] Implement V2 without editing V1.
- [x] Add master:read and master:write and grant both to ADMIN only.
- [x] Run disposable PostgreSQL 19 migration CI and verify V1 and V2 apply exactly once.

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

- [x] Implement code normalisation, field validation, dependency checks, cycle checks and conflict responses.
- [x] Create the base conversion transactionally and prevent its modification or duplication.
- [x] Record actor and before/after audit snapshots for create/update/deactivate.
- [x] Run integration tests and the complete Java/Maven suite on disposable PostgreSQL 19 (latest negative-path rerun pending).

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

- [x] Add API response parsing and HTTP contract tests before screen code.
- [ ] Build searchable lists and validated create/edit/deactivate forms.
- [x] Verify bilingual labels, tab visibility and permission-aware write controls.
- [x] Run Flutter analysis, widget/API tests, Windows debug build and artifact upload in CI. Android build/upload pending final verification in run 50761752944.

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