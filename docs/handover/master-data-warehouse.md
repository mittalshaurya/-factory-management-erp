# Master Data — engineering handover

**Project:** Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Branch:** `feature/master-data-warehouse-foundation`  
**Base:** Employee Management implementation commit `7f374200faa262ad8c46b185b00a94e896a1ca3f`  
**Design:** `docs/superpowers/specs/2026-12-21-master-data-warehouse-foundation-design.md`  
**Implementation plan:** `docs/superpowers/plans/2026-12-21-master-data-warehouse-foundation.md`  
**Requirements:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)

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

## Next module: Supplier and Purchases

The canonical requirements adopt the following initial purchasing workflow:
1. Warehouse monitors stock visibility and raises shortage/replenishment requests; Purchases selects the supplier and owns the PO.
2. Admin approves POs initially. Delegated purchasing approval requires an explicit authority and limit first.
3. A PO can contain multiple item lines. Track ordered, received, rejected and outstanding quantities per line.
4. Every physical supplier delivery creates its own Goods Receipt linked to the PO; partial/outstanding quantities remain visible.
5. Separate checks: Warehouse records physical quantity/weight checks; Quality performs technical inspection when required; Purchases reconciles PO and supplier documents.
6. Only accepted quantity is released to usable stock. Unchecked, held and rejected quantities remain unavailable for production.
7. Rejected/damaged quantity, supplier return/replacement/final disposition and differences to supplier invoices remain linked and auditable; original PO/receipt values are never overwritten.
8. The subsequent Warehouse inward/stock ledger records physical reels and locations and remains the single source of stock balances.

Implement Supplier Master, PO and Goods Receipt records as the next increment, but do not let Purchases post duplicate stock balances. Until the finer role matrix is approved, new purchasing endpoints remain Admin-only. Do not invent suppliers, supplier terms, tax rules, approval delegates or real prices.

## Resume checklist

1. Fetch the latest branch head and check the above CI runs.
2. Read the Agent Guide v0.0.7, enabled Notion skills, canonical Requirements & Decisions and Factory ERP Development Workflow Skill.
3. Search the canonical requirements for current supplier, PO and Goods Receipt fields before implementing the next increment.
4. Create Supplier/Purchases design and implementation plan, then add PostgreSQL-backed contract tests before the V3 migration and API.
5. Keep Warehouse as the sole owner of stock balances/movements; do not apply Flyway to the user's local database.
6. Update this handover and the existing canonical Notion project-memory page with verified evidence only.


## Controlled item classification — approved integration increment (2026-12-25)

Repository branch: `feature/masterdata-item-classification`, based on `integration/full-erp`.

- Approved item types: `RAW_MATERIAL`, `FINISHED_GOOD`, `SPARE_PART`.
- V24 adds nullable `items.item_type`, constrained to those values and indexed with active status. The pre-existing free-text `category` remains unchanged.
- Legacy items are deliberately left unclassified. Existing category text is not reliable enough to auto-map; an Admin must explicitly classify each legacy item before it is eligible for the typed Warehouse/Maintenance workflow.
- New Master Data API create/update calls require an item type. The Flutter POC includes a required selector and shows unclassified legacy rows.
- Maintenance availability is filtered to active `SPARE_PART` items, and Warehouse validates the type again before issue.
- Finished-box receipt is restricted to active `FINISHED_GOOD` items with base unit code `BOX`. No unit conversion or alternate box-unit alias is assumed.
- Production material issue is restricted to `RAW_MATERIAL`; a `FINISHED_GOOD`, `SPARE_PART` or unclassified legacy item cannot be issued to a Job Card. Maintenance issue remains restricted to `SPARE_PART`.
- Warehouse stock-ledger integration fixtures now send explicit item classifications and create Job Cards through the current Sales Order → Production contract. The Maintenance spare-part integration scenario also asserts that a spare part cannot be issued to Production.
- No role grants or ownership boundaries changed. No factory records were seeded and no database was migrated.
- Backend and Flutter test source has been updated. No tests were manually started. Opening/updating draft PR #19 automatically triggered eight workflow runs across two PR head commits (four workflows per commit); all eight completed with failure. Job logs were unavailable through the connected GitHub interface, so the cause is not diagnosed and these results do not establish a code-level failure. No further CI reruns are planned until usage is available. No merge or deployment occurred.

Resume: classify actual legacy item records using factory-approved data, then run PostgreSQL/Flyway, backend tests, Flutter analyze/widget tests and platform builds when CI capacity is available. Do not infer classifications from the old free-text category.
