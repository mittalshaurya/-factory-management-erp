# Maintenance Management — handover

## Ownership
- Maintenance owns breakdown reports, technician assignment, repair progress, machine-test results and breakdown closure.
- Warehouse remains the sole owner of spare-part stock, reel balances, immutable issues and reversals.
- Production owns Job Cards and stage execution. It consumes Maintenance machine availability through a read-only lookup; Maintenance resolves registered machine identity through the Master Data-owned MachineRegistryLookup port.

## Implemented integration
- Maintenance breakdown reporting, assignment, repair start and machine-test recording are implemented in the backend. A passing machine test closes the breakdown; a failed test leaves it open.
- Maintenance spare-part selection reads Warehouse reel availability filtered to active Master Data items classified SPARE_PART.
- The assigned technician can record actual spare-part usage only while the breakdown is IN_PROGRESS; Warehouse validates the accepted reel balance and posts the immutable issue. Warehouse-authorised users can reverse an original issue with a linked immutable REVERSAL.
- Production stage recording with a machine reference calls MaintenanceMachineAvailabilityLookup. Any breakdown whose status is not CLOSED blocks the stage.
- Maintenance breakdown reporting and Production machine availability share a PostgreSQL transaction-scoped advisory lock on the normalized machine reference.
- V28 adds the Master Data-owned machine registry and Maintenance-owned preventive schedules/inspections; only the Admin-only maintenance:schedule:manage permission is new.

## Remaining decision-dependent work
- Machine QR registration, Android camera/Windows USB QR lookup, permanent QR printing and preventive schedules/inspection history are implemented in source.
- **Machine photo/document attachments:** approved direction is factory-server local file storage, with encrypted files and encrypted asynchronous backup/synchronisation to Gurgaon. V29 is planned as metadata-only: each attachment belongs to a machine and may optionally link to a breakdown belonging to that same machine. Binary content stays outside PostgreSQL. Upload/download API, encryption implementation and replication worker remain subsequent work.
- Replication cadence, retention, RPO/RTO, key custody/rotation and disaster-recovery procedures remain open operational decisions.
- Machine criticality, downtime KPI definitions and notification thresholds remain open.

## Verification boundary
- Backend and Flutter test source exists, but tests/builds/CI have not been run under the current CI-credit deferral.
- V28 is source-only and unapplied. V29 is design/plan only at this checkpoint; no V29 migration has been applied. No production deployment occurred.
- Consolidated source branch: integration/full-erp-source-consolidation.

## Master Data machine registry and preventive maintenance — 2026-12-26
- Maintenance consumes the Master Data-owned MachineRegistryLookup port. Machine QR resolution requires authenticated maintenance:read; QR is not an access token.
- V28 adds nullable maintenance_breakdowns.machine_id; legacy machine_reference remains and is not auto-backfilled.
- Machine QR history includes linked breakdowns and legacy breakdowns whose text reference exactly matches immutable machine code. Spare-part usage remains sourced from Warehouse movements.
- Admin alone receives maintenance:schedule:manage. Maintenance users with maintenance:work record immutable PASS/FAIL inspections.
- PASS advances next_due_date by the configured interval. FAIL blocks Production until a later PASS for the same schedule.
- Deactivated machines cannot receive new breakdown reports, inspections, Production stage runs or WIP issues. Their QR and history remain readable.
- V28 is source-only and unapplied. Tests/builds/CI remain deferred.
