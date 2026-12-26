# Maintenance Management — handover

## Ownership

- Maintenance owns breakdown reports, technician assignment, repair progress, machine-test results and breakdown closure.
- Warehouse remains the sole owner of spare-part stock, reel balances, immutable issues and reversals.
- Production owns Job Cards and stage execution. It consumes Maintenance machine availability through a read-only lookup; it does not create or close Maintenance breakdowns. Maintenance resolves registered machine identity through the Master Data-owned `MachineRegistryLookup` port and does not query Master Data tables directly.

## Implemented integration

- Maintenance breakdown reporting, assignment, repair start and machine-test recording are implemented in the backend. A passing machine test closes the breakdown; a failed test leaves it open.
- Maintenance spare-part selection reads Warehouse reel availability filtered to active Master Data items classified `SPARE_PART`.
- The assigned technician can record actual spare-part usage only while the breakdown is `IN_PROGRESS`; Warehouse validates the accepted reel balance and posts the immutable issue. Warehouse-authorised users can reverse an original issue with a linked immutable `REVERSAL`.
- Production stage recording with a machine reference calls `MaintenanceMachineAvailabilityLookup`. Any breakdown whose status is not `CLOSED` blocks the stage.
- Maintenance breakdown reporting and Production machine availability share a PostgreSQL transaction-scoped advisory lock on the normalized machine reference. This serializes new breakdown reports against stage recording.
- No Maintenance-owned machine master or stock ledger was introduced. V28 adds the Master Data-owned machine registry and Maintenance-owned preventive schedules/inspections; only the Admin-only `maintenance:schedule:manage` permission is new.

## Remaining decision-dependent work

- Machine QR registration, Android camera/Windows USB QR lookup, permanent QR printing and preventive schedules/inspection history are implemented in source. Binary photo/document upload remains unimplemented pending a safe storage/backup/off-site synchronisation decision.
- A spare-part requirement list per machine/breakdown remains open; the current selector is category-filtered but does not infer a BOM or required quantity.
- Machine criticality, downtime KPI definitions and notification thresholds remain open. Preventive schedules use Admin-entered interval days and next-due dates; inspection PASS advances the next due date using the factory calendar (Asia/Kolkata), while an unresolved FAIL blocks Production.

## Verification boundary

- Backend and Flutter test source exists, but tests/builds/CI have not been run for the source-consolidation branch under the current CI-credit deferral.
- V28 adds the machine registry and preventive-maintenance schema but remains source-only and unapplied to any database. No production deployment occurred.
- Consolidated source branch: `integration/full-erp-source-consolidation`.

## Master Data machine registry and preventive maintenance — 2026-12-26

- Maintenance consumes the Master Data-owned MachineRegistryLookup port. Machine QR resolution requires an authenticated account with maintenance:read; the opaque permanent QR payload is not an access token.
- Existing maintenance_breakdowns.machine_reference is retained. V28 adds nullable machine_id; new reports can select a registered active machine, while legacy text-only reports remain valid. No historical free-text rows are auto-matched or backfilled.
- Machine QR history includes linked breakdowns and legacy breakdowns whose text reference exactly matches the immutable machine code. Spare-part usage remains sourced from Warehouse movements.
- Admin alone receives maintenance:schedule:manage to create/update preventive schedules. A schedule has an interval in days and a next due date. Maintenance personnel with existing maintenance:work can record immutable PASS/FAIL inspections.
- PASS advances next_due_date by the configured interval from the inspection date. FAIL leaves the schedule due and blocks Production for that machine until a later PASS is recorded for the same schedule. A schedule with a latest FAIL cannot be deactivated; disabling a different schedule does not clear a failed inspection.
- Deactivated machines cannot receive new breakdown reports, inspections, Production stage runs or WIP issues. Their QR and history remain readable. Legacy unregistered machine references keep their existing behaviour.
- V28 is source-only and unapplied. Tests/builds/CI remain deferred by the user's credit instruction. Binary photo/document upload remains an explicit storage decision because no file-storage subsystem exists.
