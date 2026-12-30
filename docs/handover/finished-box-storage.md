# Finished Box Storage — Warehouse-owned workflow

**Owner:** Warehouse Management  
**Integrated branch:** integration/full-erp  
**Warehouse migration:** V16  
**Quality inspection migration:** V17  
**Verification:** Source changes committed; tests, builds and migrations remain unrun by user instruction.

## Approved workflow and ownership

The canonical Factory ERP requirements approve a distinct Finished Box Storage workflow:
1. Approved boxes are received into storage.
2. A batch/lot entry is created.
3. Storage location is recorded.
4. Quantity and stock are updated.
5. Boxes are reserved against customer orders.
6. Boxes are issued to Dispatch.
7. Remaining stock is updated automatically.

The 2026-12-14 ownership clarification makes Warehouse Management the owner of finished-box storage and stock allocation. Dispatch owns the subsequent shipment/loading workflow. Box Quality Management remains a separate Quality-owned workflow. This implementation does not duplicate Quality, Sales, Production or Dispatch records.

## Implemented foundation

- Warehouse registers a finished-box batch against a Production Job Card validated through the read-only Production output port, a finished-box Item and a storage location. The Production Job Card row is locked while its recorded bundle output and cumulative prior Warehouse receipts are checked.
- Each physical box receives a unique BOX-... QR payload. The batch reference and every box QR code are unique.
- Production owns the bundle count and its approved 25-box-per-bundle quantity. Warehouse rejects a receipt if the Job Card is missing/cancelled, has no recorded bundles, or if cumulative Warehouse receipts would exceed the total boxes recorded by Production.
- Batch and individual box records begin in PENDING_QUALITY.
- Pending and held boxes do not create stock movements and do not contribute to usable stock.
- WarehouseFinishedBoxQualityPort is the internal Quality → Warehouse command contract. Quality owns the outcome (APPROVED, HELD, REJECTED); Warehouse owns the box state and stock ledger.
- An APPROVED outcome posts one immutable Warehouse INWARD movement of one item base unit for that box. HELD and REJECTED outcomes post no stock. The operation is transactional and idempotent for a repeated decision reference.
- The Warehouse Quality adapter updates the batch's derived clearance status and writes an audit event.
- Quality can read the Warehouse-owned pending/held box queue through GET /api/warehouse/finished-boxes/pending-quality with quality:read.
- Quality now owns `quality_finished_box_inspections`, an immutable per-box decision history with snapshots of the box, batch, Job Card, item and location references. Quality records APPROVED, HELD or REJECTED with required findings.
- Quality calls `WarehouseFinishedBoxQualityPort` inside the same database transaction as its own inspection insert. Warehouse updates the box state and posts one stock INWARD movement only for APPROVED.
- A HELD box remains in the Quality queue and can be re-inspected; each re-inspection is retained. APPROVED and REJECTED are final in Warehouse. Request idempotency keys make retries safe.
- The Quality Management screen now includes a Finished boxes tab with prior inspection history and permission-gated disposition controls. `quality:finished-box:inspect` is granted to ADMIN and QUALITY_INSPECTOR.
- Read APIs expose batch summaries, batch contents and individual box QR lookup.

## Explicit integration gates

- The Quality-owned inspection workflow is now connected to the Warehouse disposition port. Quality, not Warehouse, chooses the outcome; Warehouse alone changes stock state.
- Production now publishes a read-only finished-box output lookup. Warehouse validates the Job Card exists, is not cancelled, has at least one recorded bundle, and has enough unreceived bundle output for the requested batch. The Job Card reference remains a scalar cross-module reference; no Production foreign key or duplicate bundle count is stored in Warehouse.
- Sales Order lifecycle is not yet implemented. Order reservations and allocations are deliberately not exposed until Sales publishes an authoritative order contract.
- Dispatch consumes only a Warehouse allocation. The Warehouse-owned allocation/issue port is connected: factory exit posts one immutable ISSUE movement per original box and consumes its reservation. Customer returns use V23 and receive a fresh QR only after Quality approval.
- Each box is represented as one unit of the selected Item's base unit. Master Data must configure the finished-box Item with a base unit that counts individual boxes.
- Master Data currently stores item category as unrestricted text, with no approved finished-goods category code. The UI therefore cannot safely filter finished-box SKUs yet; the operator must select the correctly configured finished-box Item. A controlled item classification/validation contract is still required before production use.
- This increment does not add a duplicate finished-goods balance; approved boxes are posted to the existing immutable Warehouse movement ledger.

## API

- POST /api/warehouse/finished-box-batches — register a batch and generate individual box QR codes (warehouse:write).
- GET /api/warehouse/finished-box-batches — list batches with status counts (warehouse:read).
- GET /api/warehouse/finished-box-batches/{id} — retrieve a batch and its box identifiers (warehouse:read).
- GET /api/warehouse/finished-boxes/{boxCode} — resolve a scanned box QR (warehouse:read).
- GET /api/warehouse/finished-boxes/pending-quality — read pending/held box records for the Quality workflow (quality:read).
- POST /api/quality/finished-box-inspections — record an individual box's APPROVED, HELD or REJECTED disposition and findings (quality:finished-box:inspect).
- GET /api/quality/finished-box-inspections/{id} — retrieve one immutable Quality decision (quality:read).
- GET /api/quality/finished-box-inspections?warehouseFinishedBoxId={id} — retrieve decision history for a box, including prior HOLD outcomes (quality:read).

## Verification boundary

Tests/builds have not been run because CI usage remains deferred. V23 is committed but has not been applied to a local or factory database; no deployment occurred. The Quality inspection source and V17 migration, plus the Production output validation source, are committed but unverified. Sales Order and Dispatch Request lifecycle is authoritative through the Sales → Dispatch handoff. Dispatch allocation/issue is connected to the Warehouse finished-box ledger. Finished-goods item classification remains open. No new migration was added for Production output validation. This workflow is not production-ready until the full migration stream and relevant CI suites pass.
