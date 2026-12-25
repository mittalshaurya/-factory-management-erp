# Maintenance Management — handover

## Ownership

- Maintenance owns breakdown reports, technician assignment, repair progress, machine-test results and breakdown closure.
- Warehouse remains the sole owner of spare-part stock, reel balances, immutable issues and reversals.
- Production owns Job Cards and stage execution. It consumes Maintenance machine availability through a read-only lookup; it does not create or close Maintenance breakdowns.

## Implemented integration

- Maintenance breakdown reporting, assignment, repair start and machine-test recording are implemented in the backend. A passing machine test closes the breakdown; a failed test leaves it open.
- Maintenance spare-part selection reads Warehouse reel availability filtered to active Master Data items classified `SPARE_PART`.
- The assigned technician can record actual spare-part usage only while the breakdown is `IN_PROGRESS`; Warehouse validates the accepted reel balance and posts the immutable issue. Warehouse-authorised users can reverse an original issue with a linked immutable `REVERSAL`.
- Production stage recording with a machine reference calls `MaintenanceMachineAvailabilityLookup`. Any breakdown whose status is not `CLOSED` blocks the stage.
- Maintenance breakdown reporting and Production machine availability share a PostgreSQL transaction-scoped advisory lock on the normalized machine reference. This serializes new breakdown reports against stage recording.
- No separate Maintenance stock table, machine master, new migration, permission or role grant was introduced.

## Remaining decision-dependent work

- Machine QR master/registration and photo upload workflows are not claimed complete by this integration slice.
- A spare-part requirement list per machine/breakdown remains open; the current selector is category-filtered but does not infer a BOM or required quantity.
- Any preventive-maintenance schedule, machine criticality, downtime KPI or notification thresholds require approved factory rules.

## Verification boundary

- Backend and Flutter test source exists, but tests/builds/CI have not been run for the source-consolidation branch under the current CI-credit deferral.
- No database migration was added or applied. No production deployment occurred.
- Consolidated source branch: `integration/full-erp-source-consolidation`.