# Dispatch–Warehouse–Quality integration handover

## Branch
`feature/dispatch-warehouse-pdi-lifecycle`

## Implemented

- Dispatch shipment records now accept a Warehouse allocation snapshot through a Dispatch-owned adapter.
- Warehouse allocates individual Quality-cleared QR boxes from a specifically selected batch, FIFO within that batch.
- Each box is reserved through the existing Warehouse stock-reservation ledger.
- Quality PDI lookup is consumed by Dispatch. PDI must be complete and identify a truck; when a vehicle registration snapshot exists, the two are matched.
- Dispatch readiness checks require transport, Delivery Challan, active Warehouse allocation, quantity approval where applicable, and both Quality gates.
- Minor inspection failures may be overridden by Admin with evidence; critical failures cannot be overridden. Major defects and failed vehicle checks remain blocked.
- Dispatch loading scans individual QR boxes and rejects boxes not allocated to that shipment. Duplicate scans are idempotent.
- After factory exit, Dispatch can record transporter update, delivery-reported or discrepancy-reported status, with evidence references for delivery/discrepancy.
- Factory exit posts one immutable Warehouse ISSUE movement per box and consumes the associated reservation in the same transaction as Dispatch completion.
- Pre-loading cancellation releases reservations. In-progress cancellation is Admin-only and blocked after a box has been scanned. V23 handles post-customer-delivery returns; Dispatch cancellation/recall after scanning still requires its own Warehouse/Dispatch reversal workflow.
- Warehouse UI now includes Dispatch allocations; Dispatch Management is available in the main navigation.
- Warehouse finished-box QR lookup and batch counts reflect allocated/dispatched state.

## Main files

- `apps/api/src/main/java/com/factoryerp/warehouse/integration/WarehouseDispatchAllocationAdapter.java`
- `apps/api/src/main/java/com/factoryerp/dispatch/service/DispatchShipmentService.java`
- `apps/api/src/main/java/com/factoryerp/dispatch/integration/DispatchWarehouseAllocationAdapter.java`
- `apps/api/src/main/java/com/factoryerp/quality/sourceforms/QualityPdiDispatchLookupAdapter.java`
- `poc/flutter-client/lib/screens/dispatch_pages.dart`
- `poc/flutter-client/lib/screens/warehouse_pages.dart`

## Remaining blockers

1. Quality-owned per-finished-box inspection is now implemented on `integration/full-erp` through migration V17. Quality records APPROVED/HELD/REJECTED and required findings in its own immutable history, then calls the Warehouse disposition port transactionally. HELD boxes can be re-inspected; APPROVED/REJECTED are final. This source increment remains unverified until tests, migration and builds are run.
2. Product reference to Master Data finished-goods item mapping is not approved; Warehouse requires manual matching batch selection.
3. Finished-box item base unit must represent one box.
4. Sales Order and Dispatch Request lifecycle is now authoritative through the Sales-owned Dispatch Request handoff; keep Dispatch references read-only snapshots.
5. Dispatch transporter status remains separate from Sales customer delivery confirmation. V22 connects customer confirmation and Sales Order closure.
6. Cancellation/recall after scanning remains a separate blocker; V23 customer returns apply only after customer delivery.

## Test/build state

- Unit tests added/updated for PDI-to-Dispatch mapping and critical-failure policy.
- No tests, builds, migrations or deployments were run, by instruction while CI credits are unavailable.
- All commits use `[skip ci]`; no green CI status is claimed.
- Merged into `integration/full-erp` via PR #17 at `2fc8b016b9e49c745208800a1048ace9e8b8090f`; not deployed.
