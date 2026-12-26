# Warehouse Stock Ledger — engineering handover

**Project:** Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Feature branch:** `feature/warehouse-stock-ledger-java`  
**Draft PR:** [#2 — Warehouse stock ledger foundation](https://github.com/mittalshaurya/-factory-management-erp/pull/2)  
**Schema approval:** User approved the proposed logical Warehouse schema on 2026-12-22. Approval is for feature-branch implementation and disposable CI only; it does not authorise local or production migration.

## Implemented backend surface

- `GET /api/warehouse/inwards` — list recorded physical inward checks.
- `POST /api/warehouse/inwards` — record source Goods Receipt and line references, source quantity/UOM, physically checked quantity/UOM, destination location and discrepancy note.
- `GET /api/warehouse/stock?itemId=&locationId=` — derive on-hand, reserved and available balances from the movement ledger, in the item's base UOM.
- `GET /api/warehouse/movements?itemId=` — immutable movement history.
- `POST /api/warehouse/transfers` — atomic paired transfer movements, with idempotency key and reason.
- `POST /api/warehouse/stocktakes` — create a draft stocktake.
- `GET /api/warehouse/stocktakes/{id}` — retrieve count and review details.
- `POST /api/warehouse/stocktakes/{id}/lines` — snapshot book quantity and record physical count.
- `POST /api/warehouse/stocktakes/{id}/submit` — submit count for review.
- `GET /api/warehouse/stocktakes` — list stocktake history.
- `POST /api/warehouse/stocktakes/{id}/approve` and `/reject` — Admin review with mandatory reason. Approval creates adjustment movements for variances.

## Flutter POC

- Added `poc/flutter-client/lib/api/warehouse_models.dart` and Warehouse methods to `erp_api_client.dart`.
- Added `poc/flutter-client/lib/screens/warehouse_pages.dart` with Stock, Inwards and Stocktakes tabs; home navigation is permission-gated by `warehouse:read`.
- The Stock tab displays derived on-hand/reserved/available values, movement history and a transfer form.
- The Inwards tab displays recorded physical checks and clearly indicates that receipts are not usable until Quality acceptance is integrated.
- The Stocktakes tab creates/retrieves stocktakes, records physical counts, submits for review and records Admin approval/rejection.
- English/Hindi labels are included. The POC does not yet provide a receiving-entry form because Purchases/Quality reference validation is not integrated.

All Warehouse permissions are Admin-only for the initial implementation. New permissions are `warehouse:read` and `warehouse:write`; they are not inferred from an employee's department label.

## Data integrity controls

- Stock balances are calculated from movement rows; there is no editable balance column.
- Movement quantities use PostgreSQL `NUMERIC(20,6)` and Java `BigDecimal`.
- Posted movement rows are protected by a PostgreSQL trigger against update/delete; corrections must use linked reversal movements.
- Transfers post paired outgoing/incoming rows in one transaction and retain the same transfer group. The item row is pessimistically locked while validating available quantity and posting.
- A transfer cannot exceed source-location available stock; active reservations are accounted for.
- Stocktake count lines snapshot book quantity. Approval rechecks the snapshot under the item lock and blocks if stock changed after counting. Aggregate and reel-level counts cannot overlap.
- Repeated inward of the same Goods Receipt Line is blocked by a unique source-line constraint.
- A physical inward is stored as `AWAITING_QUALITY`; it does not create a stock movement or usable balance.

## Ownership and deliberate integration gates

- Purchases owns supplier, PO and Goods Receipt records. Warehouse stores external UUID references only; it does not duplicate purchasing records.
- Purchases Goods Receipt/line references and item/UOM values still need server-side validation through the integrated Purchases adapter.
- Quality owns technical inspection decisions. No endpoint in this branch can mark an inward accepted or release it to usable stock. This prevents a Goods Receipt from bypassing Quality.
- Production and Maintenance own Job Cards/maintenance records. Stock issue is not exposed until the corresponding source-reference validation contract is integrated.
- Finished-box reserve/release is connected through the Dispatch allocation port: Sales owns the request, Dispatch owns the shipment, and Warehouse validates and reserves individual available QR boxes before exit. Material-issue integrations retain their separate Production/Maintenance source validation contracts.
- Reel entity/table exists, but reel creation and mandatory reel-tracking rules remain open pending accepted inward integration and the per-item tracking policy.
- Finished-box storage and Dispatch remain separate owning modules connected through the Warehouse allocation/issue port. Sales delivery confirmation and V23 customer returns extend the same ledger without duplicating balances.

## Migration and environment safety

- Migration file: `apps/api/src/main/resources/db/migration/V6__warehouse_stock_ledger.sql`.
- Version 6 is provisional for branch integration. Other module branches have independent Flyway versions (Purchases V3/V4, Production V4/V5, Maintenance V2/V3, Quality V2). Reconcile the final migration sequence during integration; do not blindly merge conflicting version numbers.
- Flyway remains disabled by default outside disposable CI. No local database or production database was accessed or migrated. No production deployment occurred.

## Tests and verification status

Backend integration tests were added for:
- Employee permission denial.
- Physical inward recording and no usable-stock posting before Quality acceptance.
- Duplicate Goods Receipt Line prevention.
- Stocktake snapshot, approval and adjustment posting.
- Movement history.
- Transfer balance conservation, idempotency and over-transfer rejection.
- Stocktake history and adjustment movement reporting.

Flutter API contract tests were added for stock balance parsing, CSRF-protected transfers and draft stocktake creation.

**Verification limitation:** GitHub Actions runs on this feature branch are being marked failed before runner steps start. The failed job records have no step list or downloadable logs, so neither the Maven/PostgreSQL suite nor Flutter analysis/tests/builds have been verified in CI. Do not treat the branch as tested or complete until a runner executes the suite successfully.

## Next work

1. Restore/diagnose GitHub Actions runner availability and obtain a successful Java 25/PostgreSQL 19 CI run.
2. Obtain successful Flutter analysis/tests and Android/Windows debug builds for the new POC screens.
3. Continue verifying the Purchases receipt adapter and Quality acceptance reference before enabling accepted inward stock posting.
4. Integrate Production/Maintenance source validation before adding stock issues; integrate Sales/Dispatch/Production sources before enabling reservations.
5. Reconcile migration versions and permissions when module branches are integrated.
6. Keep local/production migrations and deployment out of scope unless separately approved.

## 2026-12-26 — Sales Order cancellation stock holds

- Added Warehouse-owned hold references to finished-box QR identities and stock reservations. Every finished box linked to the cancelled Sales Order's Production Job Cards becomes non-allocatable and is excluded from Quality queues and normal Dispatch allocation/QR validation.
- Existing active Dispatch reservations are marked with the cancellation reference and remain active, so they continue reducing available stock. Finished boxes without an active Dispatch reservation receive a dedicated active hold reservation, reducing aggregate available stock without changing the immutable movement ledger.
- Finished-box batch and QR views expose cancellation hold status. Quality cannot approve/release a cancellation-held box.
- No stock movement is edited, reversed, scrapped or reassigned. V26 Production Manager disposition clears module-owned cancellation holds and releases active reservations; Quality status remains authoritative. Raw-material actual-consumption/unused-material disposition and cost treatment remain open.
- Source and integration-test updates are unverified; no tests, builds, migration application or deployment occurred.

## 2026-12-26 — Resolve Sales cancellation holds into buffer availability (V26)

- On a Production Manager decision, Warehouse clears the cancellation reference from affected finished-box QR identities.
- Active reservations carrying the cancellation reference are marked RELEASED with a resolution timestamp. Existing movement records are not changed.
- Quality status remains authoritative: pending, held or rejected boxes do not become allocatable merely because the Sales cancellation hold is cleared.
- Raw material already issued to Production is not automatically returned; actual consumption/unused quantity reconciliation is still required.

## 2026-12-26 — BOM-bound material issues and automatic Finished Good mapping

- Finished-box batch receipt derives its Finished Good item from the immutable Box Specification snapshot stored on the Production Job Card. The client no longer needs to select an item; any supplied item ID must match the mapped item.
- A mapped item must remain active, classified as Finished Good and use base unit BOX. Boxes remain PENDING_QUALITY on receipt.
- Raw Material issue to a Production Job Card is restricted to the Raw Material lines in that Job Card's immutable BOM and the remaining planned requirement. Warehouse calculates net issue as ISSUE movements less linked REVERSAL movements.
- Material issue reversal is blocked after Production confirms Material Ready, while a Sales amendment review is pending, and while a cancellation hold/job closure is active.
- Net issued is not actual consumption. No unused raw material is automatically returned or transferred to buffer stock by this change.
