# Warehouse Stock Ledger Foundation — Implementation Plan

**Status:** User approved the proposed logical Warehouse schema on 2026-12-22. Backend implementation is in progress; automated verification is blocked because GitHub Actions jobs are failing before runner steps start and provide no logs.  
**Branch:** `feature/warehouse-stock-ledger-java`  
**Design:** `docs/superpowers/specs/2026-12-22-warehouse-stock-ledger-design.md`

## Goal

Deliver the Warehouse-owned raw-material ledger after the completed Master Data foundation, without duplicating Purchases' Supplier/PO/Goods Receipt records or crossing into Finished Box Storage/Dispatch.

## Non-negotiable boundaries

- Existing Java 25 / Spring Boot 4.2 / PostgreSQL API direction remains unchanged.
- Use Item, UOM conversion and Storage Location masters already created on this branch.
- Purchases branch is separate and already implements supplier, PO and GR APIs. Warehouse stores links to GR/GR-line IDs and owns its physical inward and stock posting only.
- Quality decides inspection outcomes. Only accepted quantities may become usable stock.
- Production and Maintenance own their source records; Warehouse owns the corresponding stock movement.
- The stock movement ledger is authoritative. No editable balance column or Purchases-side balance.
- No finished-box inventory, dispatch allocation or accounting valuation in this increment.
- Do not apply Flyway locally. Migration numbering must be reconciled when feature branches are integrated.

## Task 0 — Explicit schema approval (blocking)

- [x] Obtain user approval for the logical records in the design (Warehouse inward, optional reel identity, immutable stock movements, reservations, stocktake/count/approval) — approved 2026-12-22.
- [x] Confirm whether this feature may add the Warehouse persistence schema on the feature branch — approved 2026-12-22.
- [x] SQL migration and JPA entities were added only after approval.
- [ ] After approval, reconcile the final table list and Flyway version against Purchase V3/V4 and Maintenance V2/V3 during integration planning.

## Task 1 — Test contracts first (after schema approval)

**Create:** `apps/api/src/test/java/com/factoryerp/warehouse/integration/WarehouseStockLedgerIntegrationTest.java`

- [ ] Admin-only access initially; employee sessions without the explicit permission receive 403.
- [ ] Repeated inward of the same Purchases Goods Receipt Line conflicts/idempotently returns the existing posting; it never doubles stock.
- [ ] Inward physical checked quantity is recorded separately from Purchases' received quantity; discrepancies preserve source values and require explicit disposition.
- [ ] An uninspected/held/rejected delivery cannot increase usable stock.
- [ ] Only a Quality-referenced accepted quantity creates an inward stock movement.
- [ ] A transfer changes location balances but leaves total on-hand unchanged.
- [ ] A partial reel issue reduces only that reel's derived balance.
- [ ] Issue above available quantity is rejected under concurrent posting.
- [ ] Reservations reduce available but do not reduce on-hand; release restores availability without adding stock.
- [ ] A correction creates reversal/replacement movements and leaves the original immutable.
- [ ] Stocktake retains book count, physical count and variance; approval is distinct from count entry; approved difference creates an adjustment.
- [ ] Replaying an issue, reservation, transfer or adjustment request cannot post twice.
- [ ] Disposable PostgreSQL migration tests assert FKs, check constraints, unique idempotency/source refs and V1 plus integrated migration sequence.

## Task 2 — Persistence and domain (only after approval)

Candidate files:
- `apps/api/src/main/resources/db/migration/Vx__warehouse_stock_ledger.sql` (version assigned after branch migration reconciliation).
- Domain entities for Warehouse Inward, Stock Reel/Container, Stock Movement, Reservation, Stocktake and Stocktake Line.
- Repositories with transaction/locking support.

- [ ] Keep movement quantities in item base UOM using BigDecimal / NUMERIC.
- [ ] Make posted movements immutable; link corrections through reversals.
- [ ] Enforce no-negative-stock at the transactional posting boundary, not only in UI.
- [ ] Keep stock balances derived from movement rows; add a projection only if evidence later requires it.

## Task 3 — Services and API

- [ ] Define a Purchases Goods Receipt reference port; validate GR and line identity against the integrated Purchases module on merge.
- [ ] Define a Quality disposition port; never infer acceptance from a Purchases receipt.
- [ ] Implement inward, issue, transfer, reserve/release, stocktake/approval and adjustment services. (Inward, transfer, stocktake and adjustment are implemented; issue/reserve remain gated on source-module validation.)
- [ ] Implement idempotency keys/source uniqueness and transaction isolation/locking.
- [ ] Add actor, timestamp, reason and source-reference audit details.
- [ ] Keep roles Admin-only until the Warehouse role matrix is approved.

## Task 4 — POC client

- [ ] Add API response models and contract tests before screens. (Backend contracts/tests and Flutter POC screens/API client tests added; neither suite is verified yet.)
- [ ] Add read-only balance/movement views, inward check, issue, transfer, reservation and stocktake forms only once endpoint contracts are stable.
- [ ] Add bilingual English/Hindi labels.
- [ ] Show available and on-hand separately; do not let the UI calculate authoritative balances.
- [ ] Enforce server-side permission and validation.
- [ ] Verify Windows and Android analysis, tests and debug builds on CI.

## Task 5 — Verification and handover

- [ ] PostgreSQL 19 integration/migration tests and full Java Maven suite pass.
- [ ] Flutter model/API/widget tests and both platform builds pass.
- [ ] Verify repeat requests, simultaneous issues, partial reel depletion, transfers and adjustment/reversal reconciliation.
- [ ] Update README, handover and Notion with actual evidence.
- [ ] No local DB migration, production deployment or physical device verification is claimed without separate evidence.

## Dependencies to stop at

- A stable Purchases Goods Receipt reference contract is available in the parallel branch, but Warehouse inward must validate it server-side after integration.
- Quality inspection/acceptance API and Production issue/Job Card reference contract must be integrated before live cross-module workflows are enabled.
- Item-level reel-tracking rules and Warehouse role permissions remain open; do not invent them.
