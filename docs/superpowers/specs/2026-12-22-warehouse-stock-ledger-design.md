# Warehouse Stock Ledger Foundation — Design

**Date:** 2026-12-22  
**Status:** Logical schema approved by the user on 2026-12-22. Factory-specific receiving, reel-tracking, issue-authorisation and role rules remain open; implementation must not invent them.  
**Branch:** `feature/master-data-warehouse-foundation`

## 1. Goal

Build the Warehouse-owned raw-material stock ledger on top of the completed Item, UOM and Storage Location masters. The ledger will record physical inward, stock movements, reel-level remaining quantities where applicable, transfer, issue, reservations and stocktake/adjustment while maintaining Warehouse as the only owner of stock balances.

The separate Purchases branch already owns Supplier, PO and Goods Receipt records. The Warehouse module must consume those records as source references; it must not create duplicate suppliers, POs, Goods Receipts or purchasing quantities.

## 2. Approved requirements inherited from the canonical requirements page

- Stock movements are the source of truth; displayed balances are derived from and reconcilable to the movement ledger.
- Preserve individual reel identity and each reel's remaining usable weight/quantity when material is partially consumed.
- Use the simple location hierarchy from Master Data. A physical pallet reference may be recorded where useful; corrugated-sheet WIP is a combined quantity, not a separate balance for each pallet.
- Prevent ordinary transactions from creating negative stock. Correct genuine errors through audited adjustments rather than editing or deleting posted movements.
- A location transfer must be represented by a linked movement; total stock must not change because of a location change.
- Stocktakes retain book quantity, physical count, variance, counter, date and approval separately.
- Warehouse records physical damage/shortage. Admin or an explicitly authorised delegate approves write-offs; evidence/photos should be attachable.
- FIFO is recommended for raw material, with a controlled and recorded Warehouse override. Treat FIFO/override as a policy setting to confirm against the applicable material-handling process before making it mandatory in code.
- Opening quantities come from an approved cutover stocktake; do not fabricate or migrate historical transactions.

## 3. Ownership and integration boundaries

### Purchases → Warehouse inward

Purchases branch: `feature/purchase-management-java`.

Existing source records:
- Purchase Order and Purchase Order Line.
- Goods Receipt and Goods Receipt Line.
- A Goods Receipt Line has an opaque UUID, its source Purchase Order Line UUID, and the received quantity.
- The Purchase Order Line links to an optional Item Master record and a UOM. Purchases exposes order detail and Goods Receipt detail APIs.

Proposed Warehouse handoff:
- Warehouse inward stores the source Goods Receipt UUID and Goods Receipt Line UUID as external references.
- The same Goods Receipt Line must not be inward-posted twice. Repeated delivery is represented by another Goods Receipt in Purchases, not by reposting the previous receipt.
- Warehouse records the physical quantity/weight it actually checks and the location where it is placed.
- Purchases' received quantity remains unchanged and visible even when Warehouse physical check differs; discrepancy is recorded rather than overwriting the source receipt.
- A stable integration adapter must resolve the Goods Receipt Line to its Purchase Order Line, Item Master ID and UOM. Do not trust client-supplied item/UOM values without server-side verification.
- A Purchase Receipt does not create usable stock merely by existing.

### Quality → accepted stock

- Quality owns the technical inspection outcome where inspection is required.
- Only the accepted quantity is posted into usable stock.
- Unchecked, held and rejected quantities are not available to production.
- Warehouse records physical inward and applies the Quality disposition through a referenced Quality decision; it must not invent an acceptance result or duplicate Quality's inspection criteria.
- The Quality API/event contract is not available in this branch. Until agreed, the ledger must not treat receipt as accepted stock automatically.

### Production and Maintenance → stock issue

- Warehouse owns the stock issue and movement.
- Production owns Job Cards and production consumption context; Maintenance owns the repair/spare-parts usage context.
- A future issue request must reference the source Job Card or Maintenance record. The stock ledger must not create duplicate production or maintenance records.
- Use a generic source reference only as an integration seam, not as proof that the source record exists. An adapter must validate the reference when the owning module is integrated.

### Finished boxes and Dispatch

- Finished Box Storage Management and Dispatch remain separate workflows.
- Do not use this raw-material ledger as a replacement for finished-box batch storage, dispatch reservation, loading, challan or delivery records.

## 4. Proposed domain records (for approval — not final SQL)

The following is a candidate logical schema. Names and decomposition can change before implementation.

1. **Warehouse inward header/line** — link a Warehouse physical inward record to exactly one Purchases Goods Receipt and line; record physical checked quantity, discrepancy and location. A unique source Goods Receipt Line reference prevents duplicate inward.
2. **Stock reel/container** — optional physical reel/container identity linked to item, inward line, original base-unit quantity and received timestamp. For corrugated-sheet combined WIP, do not create per-pallet stock balances.
3. **Stock movement** — immutable positive quantity in the item's base UOM, item, reel/container reference (optional for bulk items), source/destination location, movement type, source reference, actor, timestamp, idempotency key and optional reversal link.
4. **Stock reservation** — quantity held against a source order/job/dispatch reference without changing on-hand stock; available quantity is on-hand less active reservations.
5. **Stocktake header/line** — stocktake date, counter, book quantity snapshot, physical count, variance, review/approval and resulting linked adjustment movement.

A separate cached balance table is not proposed in the first version. On-hand quantity should be calculated from movements; available quantity subtracts active reservations. If performance later requires a projection, the movement ledger remains authoritative and the projection must reconcile back to it.

## 5. Quantity and movement rules

- All posted movement quantities are positive `BigDecimal` amounts in the item's canonical base UOM. Convert from the source PO/receipt UOM using the item-specific conversion held in Master Data; retain the source quantity and UOM on the inward record for traceability.
- Never use floating-point arithmetic for stock.
- Inward accepted quantity increases the destination location and, where applicable, a specific reel balance.
- Issue decreases the source location/reel and must not exceed available stock after active reservations.
- Transfer records one atomic movement with both source and destination locations; total item/reel on-hand remains unchanged.
- Reservation does not change on-hand balance. Reserve/release/consume must be auditable and idempotent against the source reference.
- Adjustment requires a reason. Write-off/negative adjustment requires Admin approval or an explicitly approved delegated authority.
- A correction to a posted movement uses a linked reversal and replacement movement; never mutate the original posted row.
- Duplicate source receipts, issue requests or integration retries must not post twice. A server-generated or source-generated idempotency key is unique within its source system/reference.
- Concurrency must be handled transactionally so two users cannot both issue the same remaining reel quantity.

## 6. Reel identity and partial consumption

- The ledger must support a distinct physical reel ID/number and remaining usable quantity as an individual reel is consumed.
- A reel's balance is derived from its inward movement plus subsequent movements referencing that reel.
- A transfer preserves reel identity; partial issue reduces only the selected reel's remaining quantity.
- The exact rules for materials that are not reel-tracked, whether all raw materials require a reel number, reel-number uniqueness scope and whether partial reels can be merged are not established. Do not infer these from item category or description. The per-item tracking requirement must be confirmed before enforcing reel identity as mandatory.

## 7. API surface and implementation status

- `GET /api/warehouse/stock?itemId=&locationId=` — implemented; on-hand and available balances are derived from the ledger.
- `GET /api/warehouse/movements?itemId=&from=&to=` — implemented; auditable movement history.
- `POST /api/warehouse/inwards` — record the physical Warehouse check for a Purchases Goods Receipt.
- `POST /api/warehouse/inwards/{id}/reels` — record physical reel identities/weights when the item/process requires them.
- `POST /api/warehouse/issues` — implemented with a source reference; source-system validation is an integration task.
- `POST /api/warehouse/transfers` — implemented; transfer between locations without changing total stock.
- `POST /api/warehouse/reservations`, `/release`, and `/consume` — implemented; reservations do not change on-hand, consumption creates an issue movement.
- `POST /api/warehouse/stocktakes` — implemented; record physical counts and book snapshots.
- `POST /api/warehouse/stocktakes/{id}/submit` and `/review` — implemented; count submission and authorised review are separate.
- `POST /api/warehouse/adjustments` and `/api/warehouse/movements/{id}/reverse` — implemented; reasoned adjustments and linked reversals are audited.

The current Admin-only endpoints are a branch-local implementation. Inward creation/release is intentionally not exposed until Purchases Goods Receipt and Quality disposition adapters can validate source records. Production/Maintenance issue references also require integration validation.

## 8. Permissions and audit

The detailed department permission matrix is not yet approved. Start with the existing Admin-only access pattern unless the user approves named Warehouse permissions/roles. Do not grant permissions solely because an employee's department label says Warehouse.

Every posting, reversal, reservation, count submission, approval, discrepancy and adjustment must capture actor, server timestamp, reason/reference and before/after or resulting values. Stock movements are immutable.

## 9. Explicit exclusions from this increment

- Supplier, Purchase Order or Goods Receipt creation/editing (Purchases owns these).
- Quality inspection forms, test parameters and acceptance decisions (Quality owns these).
- Job Card or production tracking (Production owns these).
- Maintenance breakdowns/repair records (Maintenance owns these).
- Finished-box storage, dispatch allocation, truck loading and challans.
- Stock valuation, FIFO costing, purchase prices, GST, accounting, payments and detailed job costing.
- Invented opening quantities, supplier data, reel data or locations.
- Applying any migration to the user's local or production database; deployment and production-client adoption.

## 10. Remaining factory-specific decisions and integration gates

The logical schema has user approval and a branch-local V3 migration exists. Migration numbering must still be reconciled at branch integration because Purchases and Maintenance have independent migration histories. Do not blindly reuse a version number when branches merge.

The following factory-specific details remain open:
- Which item groups are individually reel-tracked versus bulk-counted.
- Whether a Goods Receipt Line may be inwarded into more than one location or reel group.
- Exact receiving discrepancy/shortage/over-receipt action and who can close it.
- Which categories require Quality inspection before stock release.
- Exact issue authorisation/validation for Production and Maintenance.
- Whether raw materials are reserved before issue, or issued directly.
- Exact FIFO override permission and reason requirements.
- Who counts and who approves a stocktake/write-off under the department access matrix.

Until these are confirmed, implement only the approved neutral ledger invariants and leave the unresolved choices configurable or gated.