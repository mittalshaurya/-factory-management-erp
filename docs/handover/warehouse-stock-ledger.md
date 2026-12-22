# Warehouse Stock Ledger — engineering handover

**Project:** Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Branch:** `feature/warehouse-stock-ledger`  
**Feature branch:** `feature/warehouse-stock-ledger` (branched from the Master Data foundation after Warehouse implementation began).  
**Approval:** User approved the proposed Warehouse stock schema on 2026-12-22.

## Scope and ownership

This increment implements the Warehouse-owned raw-material stock ledger on top of the shared Item, UOM conversion and Storage Location masters.

- Warehouse is the only owner of stock balances and stock movements.
- Purchases owns Supplier, Purchase Order and Goods Receipt source records.
- Quality owns technical inspection and acceptance decisions.
- Production and Maintenance own their source job/task records; Warehouse owns the corresponding stock issue.
- Finished Box Storage and Dispatch remain separate workflows.
- No stock valuation, FIFO costing, GST, supplier payment, finished-box allocation or dispatch process is included.

## Database schema

Additive Flyway migration: `V3__warehouse_stock_ledger.sql`.

Creates:
- `warehouse_inwards`: opaque Purchases Goods Receipt and line references, Warehouse physical checked quantities, discrepancy and disposition fields. A receipt line is unique to prevent duplicate inward.
- `stock_reels`: optional physical reel/container identities linked to inward and item.
- `stock_movements`: immutable, positive base-UOM quantities with source/destination, source references, actor, timestamp, idempotency key and reversal link.
- `stock_reservations`: active/released/consumed reservations, separate from on-hand movements.
- `stocktakes` and `stocktake_lines`: count date/counter, book quantity, physical count, variance and separate review/approval state.

Stock balances are derived from movements. Available quantity is on-hand less active reservations. There is no editable balance column. A PostgreSQL trigger blocks UPDATE/DELETE on posted movement rows; corrections use linked reversal movements.

Migration grants `warehouse:read` and `warehouse:write` to ADMIN only. No Warehouse department role has been inferred or granted. The detailed individual-account role matrix remains unapproved.

**Integration warning:** V3 is valid only on this feature branch's current V1/V2 history. Purchases and Maintenance have independent migration histories that also use V3/V2/V3. Reconcile all Flyway versions when branches are integrated; do not apply this branch migration to a local or production database before integration reconciliation and explicit approval.

## Implemented API surface

All endpoints require the explicit Warehouse permission. Current migration grants both permissions to ADMIN only.

- `GET /api/warehouse/stock?itemId=&locationId=` — derived on-hand, reserved and available base quantities.
- `GET /api/warehouse/movements?itemId=&from=&to=` — latest 500 movements.
- `POST /api/warehouse/issues` — issue from a location against a source type/UUID.
- `POST /api/warehouse/transfers` — atomic source/destination movement; source and destination must differ.
- `POST /api/warehouse/reservations` — reserve without reducing on-hand.
- `POST /api/warehouse/reservations/{id}/release` — release reservation.
- `POST /api/warehouse/reservations/{id}/consume` — close reservation and create the linked stock issue movement.
- `GET /api/warehouse/reservations?itemId=` — reservation history.
- `POST /api/warehouse/adjustments` — reasoned signed adjustment.
- `POST /api/warehouse/movements/{id}/reverse` — append-only reversal.
- `GET /api/warehouse/stocktakes?status=` and `GET /api/warehouse/stocktakes/{id}` — stocktake history/detail.
- `POST /api/warehouse/stocktakes` — record book snapshot and physical count lines.
- `POST /api/warehouse/stocktakes/{id}/submit` — submit count for review.
- `POST /api/warehouse/stocktakes/{id}/review` — approve/reject; approval posts adjustment movements for variances.

Movement/adjustment/issue/reservation operations lock the item row inside a transaction before calculating availability and writing. Requests use unique idempotency keys; replay validation checks the movement/reservation identity and quantity before returning the prior result. Issues, transfers and negative adjustments cannot reduce unreserved stock below zero.

## Flutter POC

- Added Warehouse module navigation, gated by `warehouse:read`.
- Added stock-balance and movement-history tabs.
- Added Admin-gated transfer, signed adjustment and stocktake entry/review controls.
- Added API client methods and typed models.
- Added English/Hindi Warehouse labels and model parsing tests.
- Issue and reservation UI are deliberately not exposed yet because the owning Production/Maintenance/Dispatch source-reference workflows are not integrated into this branch.

## Verification status — do not overstate

- Added disposable PostgreSQL 19 migration contract tests for the new tables, indexes and Admin-only permission grants.
- Updated the existing migration test to expect V1–V3 and 12 permissions.
- Added backend integration tests for permission denial, stock adjustment, issue, idempotency, over-issue blocking, transfer, reservation and stocktake approval.
- Added Flutter Warehouse model tests.
- GitHub Actions has repeatedly marked newly queued jobs failed without any job steps or logs (`logs_url=null`, `steps=null`). A retry of run 51019953489 also failed before steps were created. This is consistent with a runner/startup problem, not a recorded test assertion. No successful test/build result exists for the new Warehouse code yet. Retry when GitHub Actions runner availability recovers.
- No migration was applied to the user's local or production database.
- No physical Windows/Android device test or deployment is claimed.

## Remaining work at the module dependency boundary

1. Retry Java/PostgreSQL 19 and Flutter Windows/Android CI once runners are available; fix any compile, migration or test errors revealed.
2. Integrate the Purchases receipt-reference adapter before enabling physical inward entry. The current branch stores opaque GR/GR-line IDs but does not yet validate them against Purchases.
3. Integrate the Quality disposition adapter before any inward quantity can be released to usable stock. Pending/held/rejected stock must never become available.
4. Integrate Production and Maintenance source references before enabling their issue flows.
5. Confirm item-level reel-tracking rules and implement inward/reel creation only after those rules and the Purchases/Quality contracts are available.
6. Reconcile Flyway versions across feature branches before merge. Keep Flyway disabled locally; do not deploy or apply migrations.

## Safety notes

- No sample factory stock, reel numbers, supplier receipts or opening balances are seeded.
- Opening stock must come from an approved cutover stocktake.
- No negative stock override, FIFO policy, item reel requirement or delegated Warehouse permission has been invented.
- The stocktake count and review are separate API operations; review approval is audit-recorded.
