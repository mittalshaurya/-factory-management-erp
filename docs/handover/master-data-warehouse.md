# Master Data — engineering handover

**Project:** Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Current source branch:** `integration/full-erp-source-consolidation`  
**Original foundation branch:** `feature/master-data-warehouse-foundation`  
**Base:** Employee Management implementation commit `7f374200faa262ad8c46b185b00a94e896a1ca3f`  
**Design:** `docs/superpowers/specs/2026-12-21-master-data-warehouse-foundation-design.md`  
**Implementation plan:** `docs/superpowers/plans/2026-12-21-master-data-warehouse-foundation.md`  
**Requirements:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)

## Current consolidation status — 2026-12-26

- Controlled item classification is carried into `integration/full-erp-source-consolidation` from the original `feature/masterdata-item-classification` branch. V24 is after the existing V21–V23 Sales migrations.
- `RAW_MATERIAL`, `FINISHED_GOOD` and `SPARE_PART` are enforced by Production material issue, Maintenance spare-part issue/selector, finished-box receipt and Dispatch allocation. Finished goods require base unit `BOX`.
- Legacy item rows remain NULL/unclassified until Admin explicitly classifies them from approved factory data. Free-text category values are not used to infer type.
- The consolidated branch also contains Sales delivery/returns, Maintenance machine availability and the Production final Quality gate. It is a source candidate only; no tests/builds/CI/Flyway migration or deployment have been run.

## Purpose

This is the first Phase 2 increment. It creates the shared master references required by Purchases and Warehouse: units of measure, item masters, item-specific conversions and storage locations. It deliberately does not maintain stock balances or create purchase orders/goods receipts.

## Implemented backend

Java 25 / Spring Boot 4.2.0 API, with V2 Flyway migration and JPA persistence.

| Endpoint | Purpose | Permission |
| --- | --- | --- |
| `GET /api/masters/units` | List UOMs | `master:read` |
| `POST /api/masters/units` | Create UOM | `master:write` |
| `PUT /api/masters/units/{id}` | Update/deactivate UOM | `master:write` |
| `GET /api/masters/items` | List items | `master:read` |
| `POST /api/masters/items` | Create item | `master:write` |
| `PUT /api/masters/items/{id}` | Update/deactivate item | `master:write` |
| `GET /api/masters/items/{id}/conversions` | List item-specific conversions | `master:read` |
| `POST /api/masters/items/{id}/conversions` | Add alternate conversion | `master:write` |
| `GET /api/masters/locations` | List storage locations | `master:read` |
| `POST /api/masters/locations` | Create storage location | `master:write` |
| `PUT /api/masters/locations/{id}` | Update/deactivate location | `master:write` |

V2 creates `units_of_measure`, `items`, `item_unit_conversions` and `storage_locations`, using case-insensitive unique indexes, foreign keys and checks. A newly created item automatically receives a single base-unit conversion of exactly 1.000000. Alternate factors use `NUMERIC(20,6)` and Java `BigDecimal`. Hard deletes are not exposed; dependencies prevent unsafe deactivation. Location ancestor cycles are rejected.

Successful mutations are audited using the existing audit service with actor and before/after values. Both `master:read` and `master:write` are granted to the existing ADMIN role only. No Warehouse/Quality department permission has been inferred from a department label; the detailed individual-account role matrix remains a separate approval.

## Flutter POC

Under `poc/flutter-client/` only (production `apps/client/` untouched). The Master Data home view has tabs for Units, Items and Locations, with create/edit/deactivate forms and item-specific alternate conversion management. The new UI has English/Hindi labels and only shows write controls when the account has `master:write`; the API remains authoritative.

Current UI is intentionally small: list/refresh and forms are present; server-side search/filtering is not implemented yet. No sample factory items, UOMs, conversion factors or locations are seeded.

## Automated verification

- TDD RED: authenticated Admin request to `GET /api/masters/units` returned 404 before implementation.
- Backend integration tests: Admin read/create, EMPLOYEE 403, code normalisation, duplicate-code conflict, base-conversion creation and ancestor-cycle rejection.
- PostgreSQL 19 disposable CI migration test: V1 and V2 applied once and repeat-run idempotency asserted.
- Employee integration test suite now independently migrates the disposable DB in `@BeforeAll`, preventing test-order dependence.
- Backend CI: [run 50761752858](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761752858) — passed.
- Flutter CI: [run 50761752944](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761752944) — Windows analysis/tests/debug build and artifact upload passed. Android analysis/tests passed; APK build/upload was still in progress at the time this handover was first written. Recheck the run before claiming both platform builds are green.

These are automated POC results. There has been no live API connection to the factory instance, no production deployment and no local database migration.

## Boundaries and exclusions

- Flyway stays disabled by default. Never apply V2 to the user's local PostgreSQL database without the explicit approval required by the project governance.
- Do not populate factory records from guesses: obtain actual unit names, item codes, descriptions/specifications, conversion factors and location hierarchy from the factory.
- Opening balances require a separately approved and reconciled stocktake.
- This increment does not include supplier master, PO, goods receipts, supplier invoices, returns, receiving quality/warehouse check forms or stock movement postings.
- No stock balance is maintained in Purchases. Purchases owns supplier/PO/GR records; Warehouse owns inward entries, authoritative stock balances and movements.
- Finished-box storage and Dispatch remain separate workflows.
- Physical scanner testing was explicitly skipped for the Employee module. Target phone camera, physical printer, PDF Devanagari font, offline cache/outbox/recovery and release packaging remain unverified.
- Employment contract PDF still requires the company-approved template and terms.

## Supplier, Purchases and Quality inward — implementation baseline already present

Repository inspection confirms that Supplier/Purchases and the Quality inward-disposition integration are already implemented on `integration/full-erp`; the earlier “next module” checklist was stale.

- V11 creates the Supplier master; V12 creates Purchase Orders, PO lines, Goods Receipts and receipt lines. Source lives under `com.factoryerp.purchases` with supplier, PO and receipt APIs.
- Purchase owns supplier records, PO lines and received-quantity totals. Each receipt line must belong to the selected PO. Partial receipts accumulate; over-receipt remains visible as a negative outstanding quantity instead of rewriting ordered quantity.
- Warehouse owns physical inward, item/unit/location checks, reel records and stock balances. Its Purchase adapter verifies the Goods Receipt line, item, unit and received quantity and prevents a PO receipt line from being inwarded twice.
- V15 and the Quality inward API provide an independent Quality disposition. Only ACCEPT posts the accepted quantity to the Warehouse ledger; HOLD and REJECT never create usable stock. Reel-tracked inward currently requires acceptance of the full registered reel total; per-reel partial disposition is not implemented.
- Backend test source exists in `PurchaseManagementIntegrationTest` and `WarehouseStockLedgerIntegrationTest` for supplier/PO/receipt behaviour, receipt accumulation, wrong-order-line rejection, inward matching and Quality ACCEPT/HOLD/REJECT outcomes.
- New Purchases endpoints remain Admin-only, consistent with the approved initial purchasing permission boundary. No purchasing role/delegate grants were broadened.
- The current source slice does not implement supplier tax/credit terms, purchase invoice reconciliation, supplier returns/replacements, or a separate PO approval state. Those details remain open; do not invent them or alter the current Admin-only workflow without approval.
- Tests/builds have not been run during the current CI deferral. No Flyway migration has been applied to a local or factory database and no deployment has occurred.

## Remaining integration gates and verification

1. The source slices have been assembled on `integration/full-erp-source-consolidation`; keep the candidate separate from `integration/full-erp` until CI capacity is available and the full migration/test matrix can be checked.
2. Once CI capacity is available, run the PostgreSQL/Flyway backend integration suite, backend unit tests, Flutter analyze/widget tests and supported platform builds. Treat missing workflow logs or empty checks as unverified, never as a pass.
3. Classify legacy item records only from factory-approved data. Existing free-text category values are not a safe mapping source.
4. Do not invent a BOM/material requirement list, raw-material consumption/wastage allocation rules, a final Job Card Quality-clearance authority, or CEO dashboard KPIs. Those require explicit factory decisions before schema or workflow changes.
5. Keep code, tests and README in the repository; update this handover and the existing canonical Notion requirements page with verified evidence only.

## Controlled item classification — approved integration increment (2026-12-25)

Original classification branch: `feature/masterdata-item-classification`, based on `integration/full-erp`; current combined source candidate: `integration/full-erp-source-consolidation`.

- Approved item types: `RAW_MATERIAL`, `FINISHED_GOOD`, `SPARE_PART`.
- V24 adds nullable `items.item_type`, constrained to those values and indexed with active status. The pre-existing free-text `category` remains unchanged.
- Legacy items are deliberately left unclassified. Existing category text is not reliable enough to auto-map; an Admin must explicitly classify each legacy item before it is eligible for the typed Warehouse/Maintenance workflow.
- New Master Data API create/update calls require an item type. The Flutter POC includes a required selector and shows unclassified legacy rows.
- Maintenance availability is filtered to active `SPARE_PART` items, and Warehouse validates the type again before issue.
- Finished-box receipt is restricted to active `FINISHED_GOOD` items with base unit code `BOX`. No unit conversion or alternate box-unit alias is assumed.
- Production material issue is restricted to `RAW_MATERIAL`; a `FINISHED_GOOD`, `SPARE_PART` or unclassified legacy item cannot be issued to a Job Card. Maintenance issue remains restricted to `SPARE_PART`.
- Dispatch allocation revalidates `FINISHED_GOOD` and base unit `BOX`, so legacy finished-box batches with unclassified or incompatible items cannot bypass the receipt guard. Unit-test source covers raw material, unclassified legacy items and a non-BOX base unit.
- Warehouse stock-ledger integration fixtures now send explicit item classifications and create Job Cards through the current Sales Order → Production contract. The Maintenance spare-part integration scenario also asserts that a spare part cannot be issued to Production.
- No role grants or ownership boundaries changed. No factory records were seeded and no database was migrated.
- Backend and Flutter test source has been updated. No tests were manually started. Opening/updating draft PR #19 automatically triggered eight workflow runs across two PR head commits (four workflows per commit); all eight completed with failure. Job logs were unavailable through the connected GitHub interface, so the cause is not diagnosed and these results do not establish a code-level failure. No further CI reruns are planned until usage is available. No merge or deployment occurred.

Resume: classify actual legacy item records using factory-approved data, then run PostgreSQL/Flyway, backend tests, Flutter analyze/widget tests and platform builds when CI capacity is available. Do not infer classifications from the old free-text category.

## Machine Registry — 2026-12-26

- V28 adds Master Data-owned master_machines with a unique case-insensitive immutable machine code and an opaque random UUID QR payload. QR payload and machine code cannot be edited or rotated; machines are deactivated, never deleted.
- Admin uses existing master:read/master:write permissions to create, update and deactivate machine master fields: name/type, manufacturer/model/serial, installation date, location and specification notes. No permission grants were broadened.
- Maintenance and Production consume the read-only MachineRegistryLookup contract. Maintenance technicians resolve a machine through maintenance:read; Production can list active machines through production:read.
- Warehouse remains the authority for spare-part stock and movements. Maintenance displays spare-part usage through the existing Warehouse read port; it does not create a duplicate spare-parts ledger.
- Binary machine photo/document storage is not yet implemented. The repository has no file storage subsystem; choose DB binary storage versus a local file store only after considering database size, backup and off-site synchronisation.
- V28 has not been applied to any database; no machine rows are seeded or inferred from legacy references.
