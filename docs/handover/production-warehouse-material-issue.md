# Production and Warehouse material issue integration

Status: implemented on feature/warehouse-production-material-issue; tests are added but have not been run.

## Ownership
- Warehouse owns physical reel registration, stock movements, balances, issue and reversal.
- Quality owns inward inspection and disposition.
- Production owns Job Cards and exposes a read-only Job Card lookup contract to Warehouse.

## Workflow
1. Purchase records the goods receipt and line.
2. Warehouse records one inward for the goods-receipt line.
3. Warehouse registers physical reel labels and quantities against that inward. Reel quantities must sum exactly to the checked inward quantity; stored reel quantities are converted to the item's base unit.
4. Quality records ACCEPT/HOLD/REJECT. For reel-tracked inwards, ACCEPT is allowed only when the accepted quantity equals the complete registered reel total. Warehouse posts one INWARD movement per accepted reel. Partial aggregate acceptance is rejected rather than arbitrarily assigning accepted weight to reels.
5. Warehouse issues any available portion of an accepted reel to a valid, non-closed Production Job Card, using FIFO by default. A later reel requires a recorded Warehouse override reason. Each movement is linked to the Job Card and has an idempotency key.
6. Warehouse can reverse the full original issue through a linked REVERSAL movement.

## API
- Warehouse UI now has a Material issues tab with Job Card and location selection, available FIFO reel balances, issue/reversal actions, and reel registration from the Inwards tab.
- POST /api/warehouse/inwards/{id}/reels
- GET /api/warehouse/inwards/{id}/reels
- GET /api/warehouse/reels/{id}/balance?locationId=...
- POST /api/warehouse/material-issues
- GET /api/warehouse/material-issues?jobCardId=... (Warehouse or Production read permission)
- POST /api/warehouse/material-issues/{movementId}/reverse

## Explicit limits
- No release-time reservation is created; the recorded workflow is physical issue to a Job Card.
- No BOM/material requirement model or Production-side consumption/wastage ledger has been introduced.
- Reel-tracked inward must be accepted in full until per-reel Quality disposition is implemented.
- No database migration was added. Existing warehouse_stock_reels and immutable stock-movement tables are reused.
- Tests/builds/migrations were not run.