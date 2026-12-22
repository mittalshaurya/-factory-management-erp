# Warehouse Stock Ledger Foundation — Implementation Plan

**Status:** Schema approved; independent Warehouse backend and POC implementation in progress. Integration and CI verification remain open.  
**Branch:** `feature/master-data-warehouse-foundation`  
**Design:** `docs/superpowers/specs/2026-12-22-warehouse-stock-ledger-design.md`  
**Handover:** `docs/handover/warehouse-stock-ledger.md`

## Goal

Deliver the Warehouse-owned raw-material ledger after the Master Data foundation, without duplicating Purchases' Supplier/PO/Goods Receipt records or crossing into Finished Box Storage/Dispatch.

## Non-negotiable boundaries

- Existing Java 25 / Spring Boot 4.2 / PostgreSQL API direction remains unchanged.
- Use Item, UOM conversion and Storage Location masters already created on this branch.
- Purchases owns Supplier, PO and GR source records. Warehouse owns physical inward, stock balances and stock movements only.
- Quality decides inspection outcomes. Only accepted quantities may become usable stock.
- Production and Maintenance own their source records; Warehouse owns the corresponding stock movement.
- The stock movement ledger is authoritative. No editable balance column or Purchases-side balance.
- No finished-box inventory, dispatch allocation or accounting valuation in this increment.
- Do not apply Flyway locally. Migration numbering must be reconciled when feature branches are integrated.

## Task 0 — Schema approval

- [x] User approved the logical Warehouse schema on 2026-12-22.
- [x] Add the Warehouse schema to this feature branch.
- [ ] Reconcile final Flyway version against Purchases and Maintenance branch histories before integration.

## Task 1 — Test contracts

- [x] Add disposable PostgreSQL 19 migration contract tests for Warehouse tables, unique indexes and Admin-only permissions.
- [x] Add backend integration coverage for employee permission denial, adjustment, issue, issue idempotency, over-issue rejection, transfer, reservation and stocktake approval.
- [x] Add Flutter model parsing tests for balances, movements and stocktakes.
- [ ] Run the tests successfully. GitHub Actions jobs have recently failed before runner steps/logs were created; retry when runner availability recovers.
- [ ] Add and verify concurrent issue/reversal and reservation release/consume cases.
- [ ] Add integration tests for Purchase GR duplicate prevention and Quality-gated release after the owning modules are integrated.

## Task 2 — Persistence and domain

- [x] Add V3 candidate migration with Warehouse inward, stock reel, movement, reservation, stocktake and stocktake-line records.
- [x] Use NUMERIC(20,6) and positive base-unit movement quantities.
- [x] Add database-level immutable movement trigger; corrections use linked reversals.
- [x] Add unique idempotency keys and unique source Goods Receipt Line reference.
- [x] Keep stock balances derived from movement rows; available quantity subtracts active reservations.
- [ ] Reconcile migration numbering during branch integration; V3 is branch-local and not ready to apply to a merged database.

## Task 3 — Services and API

- [x] Implement derived stock and movement-history reads.
- [x] Implement issue, transfer, reserve/release/consume, signed adjustment and reversal services.
- [x] Implement stocktake count, submission, review and adjustment posting.
- [x] Lock item rows transactionally before stock availability checks.
- [x] Add actor, timestamp, reason and source-reference audit details.
- [x] Keep roles Admin-only.
- [ ] Implement Purchases GR lookup and Warehouse inward only after the Purchases adapter is integrated.
- [ ] Implement Quality disposition validation and accepted-quantity release only after the Quality adapter is integrated.
- [ ] Validate Production/Maintenance source references when those modules are integrated.

## Task 4 — Flutter POC

- [x] Add Warehouse API response models and API client methods.
- [x] Add stock balance and movement history screens.
- [x] Add Admin-gated transfer, adjustment and stocktake count/review actions.
- [x] Add English/Hindi labels and Warehouse home navigation.
- [ ] Add inward/reel screens after Purchases and Quality contracts are integrated.
- [ ] Verify Windows and Android analysis, tests and debug builds on CI.

## Task 5 — Verification and handover

- [x] Add repository engineering handover with current scope, endpoints, boundaries and risks.
- [ ] PostgreSQL 19 integration/migration tests and full Java Maven suite pass.
- [ ] Flutter model/widget tests and both platform builds pass.
- [ ] Verify repeat requests, simultaneous issues, partial reel depletion, transfers and adjustment/reversal reconciliation.
- [x] Record that no local DB migration, production deployment or physical device verification has occurred.

## Dependencies to stop at

- Purchases GR lookup is required before enabling inward creation or trusting a GR line's item/UOM.
- Quality disposition is required before any inward quantity can become usable stock.
- Production and Maintenance source-reference validation is required before their issue workflows are enabled.
- Item-level reel-tracking rules and Warehouse role permissions remain open; do not invent them.
- Migration versions must be reconciled across parallel branches before merge.
