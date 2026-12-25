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

- Warehouse can register a finished-box batch against an opaque Production Job Card reference, finished-box Item and storage location.
- Each physical box receives a unique BOX-... QR payload. The batch reference and every box QR code are unique.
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
- Production Job Card references are stored as external references. The integrated Production module does not yet publish an authoritative finished-box output/quantity contract; do not treat the reference as validated production output.
- Sales Order lifecycle is not yet implemented. Order reservations and allocations are deliberately not exposed until Sales publishes an authoritative order contract.
- Dispatch must consume only a Warehouse allocation. Dispatch's existing string references are not a substitute for a Warehouse allocation/issue contract. Box issue to Dispatch remains gated until that integration exists.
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

No tests, builds, database migrations or deployments have been run. The Quality inspection source and migration are committed but unverified. Production output validation and authoritative Sales order lifecycle remain open; Dispatch allocation/issue is already connected to the Warehouse finished-box ledger. This workflow is not production-ready until the full migration stream and relevant CI suites pass.
