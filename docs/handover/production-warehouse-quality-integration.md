# Production–Warehouse–Quality integration handover

## Implemented on `integration/full-erp`

- Warehouse owns physical raw-material issue. Existing Warehouse issue workflow deducts the actual quantity from a specific reel and records the Production Job Card as the source record.
- FIFO is the default. A later reel requires a recorded Warehouse override reason. Reversals are separate immutable ledger movements.
- Added `ProductionWarehouseMaterialIssueLookup` and a Warehouse-owned adapter. Production reads Warehouse issue/reversal history through this port; Production cannot write stock.
- Added `GET /api/production/job-cards/{id}/material-issues`.
- Added Production client API models and a Job Card view that displays Warehouse issue/reversal history.
- Added Quality report history to the Production Job Card screen, using the existing Quality query by Job Card reference. It displays report status and individual observations without inventing an overall pass/fail disposition.
- Production's material-ready audit captures issue and reversal movement counts at confirmation.

## Deliberate limits

- No BOM/material requirement list exists. Material-ready does not claim that all required material quantities have been issued; the UI and audit show recorded movements only.
- Quality report status and observation deviations are not a final Job Card-level clearance. No new Quality schema or disposition has been invented.
- Sales Order references remain text because Sales Order lifecycle is not yet implemented.
- No new database schema or migration was added.

## Verification

- Added an adapter unit test, but no tests/builds/migrations were run because the user deferred verification until CI credits reload.
- Commits use `[skip ci]`; no CI pass is claimed.
- Changes are committed directly on `integration/full-erp` and are not deployed.


## Production → Quality Job Card reference integration — 2026-12-25

- Extended the Production-owned `ProductionJobCardLookup` port with exact Job Card number lookup.
- Quality job-level report submission now validates the supplied Job Card reference against Production before writing a report. Unknown references are rejected; the canonical Job Card number is stored and audited.
- The Production adapter remains the only code that reads Production Job Card persistence. Quality does not import Production repositories or create a duplicate Job Card.
- This is identity validation only. It does not infer report completeness or final Quality clearance and does not invent mandatory form sets.
- Added Production adapter tests and a Quality integration test for unknown Job Card rejection. No tests/builds were run; the branch remains unverified.
