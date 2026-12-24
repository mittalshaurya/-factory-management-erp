# Purchases Management Implementation Plan

> **For agentic workers:** Implement task-by-task using the repository's Test-Driven Development workflow. Each task begins with a failing test and ends with verification.

**Goal:** Deliver a secured, auditable Purchases API for supplier masters, purchase orders and goods receipts without taking ownership of Warehouse stock.

**Architecture:** Add a Purchases domain to the existing Java/Spring Boot modular monolith. Reuse Item, UnitOfMeasure, authentication, permission and AuditService foundations. Version the schema with Flyway; do not apply migrations to the user's local database.

**Tech Stack:** Java 25, Spring Boot 4.2.0, Maven, JPA, PostgreSQL 19, Flyway and MockMvc/PostgreSQL integration tests.

**Spec:** `docs/superpowers/specs/2026-12-21-purchase-management-design.md`

## Global Constraints

- Installed Windows and Android clients use the secured backend API; no direct client-to-database access.
- Factory operations remain local-first over the LAN during internet outages.
- Warehouse owns authoritative stock and stock movements; Purchases owns suppliers, POs and GR records.
- Keep Quality, Maintenance, Sales, Warehouse, Production and Dispatch responsibilities separate.
- Admin write actions are auditable; do not grant broad permissions or invent roles.
- Do not add GST/e-invoicing/e-way bills, accounting, supplier portals, payments or other later-phase features.
- PostgreSQL 19 is the disposable CI database. Flyway remains disabled by default for local application startup.
- Production code follows RED → GREEN → REFACTOR; verify actual CI results before making completion claims.

## Review Focus

- Supplier code casing/whitespace and duplicate values must not permit duplicate suppliers.
- Invalid, inactive or mismatched Item/UOM references must not enter purchase orders.
- A goods receipt must never refer to a line from another PO.
- Partial and over-receipts must keep exact decimal quantities and be reported without truncating actual delivered quantities.
- Purchase receipt creation must not post stock or bypass Warehouse ownership.

---

### Task 1: Supplier records

**Files:**
- Create: `apps/api/src/main/java/com/factoryerp/purchases/domain/Supplier.java`
- Create: `apps/api/src/main/java/com/factoryerp/purchases/repository/SupplierRepository.java`
- Create: `apps/api/src/main/java/com/factoryerp/purchases/service/SupplierService.java` (supplier master)
- Create: `apps/api/src/main/java/com/factoryerp/purchases/controller/PurchaseController.java`
- Create: `apps/api/src/main/resources/db/migration/V3__purchase_suppliers.sql`
- Test: `apps/api/src/test/java/com/factoryerp/purchases/integration/PurchaseManagementIntegrationTest.java`

**Interfaces:**
- Consumes: `AuditService.record(UUID, String, String, UUID, String, Map<String,Object>, Map<String,Object>)`; existing `ErpPrincipal`; existing API exception handling.
- Produces: Supplier create/list/detail/update operations; `purchases:read` and `purchases:write` permissions.

- [ ] Write failing MockMvc tests for ADMIN supplier create/list/update and case-insensitive duplicate rejection.
- [ ] Run the targeted integration test and confirm the missing endpoint fails.
- [ ] Add the supplier schema, entity, repository, service and controller.
- [ ] Verify the targeted tests pass and inspect the audit row.
- [ ] Commit the supplier capability.

### Task 2: Purchase orders and lines

**Files:**
- Create: `apps/api/src/main/java/com/factoryerp/purchases/domain/PurchaseOrder.java`
- Create: `apps/api/src/main/java/com/factoryerp/purchases/domain/PurchaseOrderLine.java`
- Create/modify: Purchases repositories, order/receipt service, controller and V4 migration.
- Modify: `apps/api/src/test/java/com/factoryerp/purchases/integration/PurchaseManagementIntegrationTest.java`

**Interfaces:**
- Consumes: Supplier records; existing `Item`, `UnitOfMeasure` and `ItemUnitConversion`.
- Produces: PO create/list/detail with categorised lines, generated PO number and optional item mapping.

- [ ] Write failing tests for PO create with both categories, multiple lines, invalid unit/item and supplier validation.
- [ ] Run tests and confirm they fail because PO endpoints are absent.
- [ ] Implement PO header and line persistence; validate active supplier/UOM and optional item conversion.
- [ ] Verify PO detail returns ordered quantities and stable generated identifiers.
- [ ] Commit the PO capability.

### Task 3: Goods receipts and quantity visibility

**Files:**
- Create: `apps/api/src/main/java/com/factoryerp/purchases/domain/GoodsReceipt.java`
- Create: `apps/api/src/main/java/com/factoryerp/purchases/domain/GoodsReceiptLine.java`
- Create: corresponding repositories.
- Modify: Purchases service/controller and V4 migration.
- Modify: `PurchaseManagementIntegrationTest.java`

**Interfaces:**
- Consumes: PurchaseOrder and PurchaseOrderLine.
- Produces: receipt create/list/detail; line-level cumulative received quantity, outstanding quantity and over-received flag.

- [ ] Write failing tests for partial receipts, wrong-PO-line rejection, duplicate PO line in a receipt and over-receipt visibility.
- [ ] Run tests and confirm expected missing endpoint/behaviour failures.
- [ ] Implement receipt stage `RECEIVED` and persist the physical receipt record; do not post Warehouse stock.
- [ ] Verify cumulative quantities across multiple receipts and audit history.
- [ ] Commit the receipt capability.

### Task 4: CI, documentation and handover

**Files:**
- Create: `.github/workflows/purchases-api-ci.yml`
- Create: `docs/modules/purchase-management-design.md`
- Create: `docs/handover/purchase-management.md`
- Modify: `apps/api/README.md` and root `README.md` only if needed.

- [ ] Configure branch-specific Java 25 + disposable PostgreSQL 19 CI.
- [ ] Run the full Maven test suite and read the final workflow result.
- [ ] Review access controls, audit snapshots, decimal arithmetic and Warehouse boundary.
- [ ] Record exact CI run, commit and outstanding factory decisions in the handover.
- [ ] Commit final documentation.

## Completion gate

A task is complete only after the relevant tests have run and passed. Module completion additionally requires full Maven CI, migration application on the disposable CI database, documentation and handover. No production database migration, deployment or merge to main is included.


---

## Implementation progress — 2026-12-22

### Backend status

Tasks 1–3 are implemented on feature/purchase-management-java. Backend scope includes supplier CRUD, PO create/list/detail, goods-receipt create/list/detail, validation, audit events and additive V3/V4 migrations.

The full API suite passed on commit 7fcc698eed70abc8aa32110b3a6936708a778261 in [CI run #22](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011218476): 33 total tests, including 15 Purchases integration tests, with zero failures/errors.

### Client POC status

Added a permission-gated Purchases section to the disposable Flutter client POC:
- Supplier list/create/edit/active state.
- PO creation with multiple lines, supported categories, optional Master Data Item and UOM linking.
- PO detail and receipt quantity visibility.
- Multi-line GR creation and GR list/detail.
- English/Hindi labels.
- Model parsing and widget tests for Purchases screens.

The Flutter branch CI trigger is enabled. The Master Data widget tests were isolated from live HTTP by introducing a fake API. Latest Flutter run [#112](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867304) and latest API run [#26](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867325) were in progress when this update was written; update verification after completion.

### Independence and deferred integrations

Purchases can now continue its own supplier/order/receipt functionality without Sales, Employee, Quality, Warehouse, Maintenance or Production business APIs. It reuses shared ERP foundations only: authentication/permissions/audit and Master Data items/UOM.

No Warehouse stock posting, Quality acceptance state, PO approval/payment/tax/accounting flow or other unapproved rule has been introduced. Those remain separate contracts or open factory decisions. No local/production migration, deployment or merge to main is included.
