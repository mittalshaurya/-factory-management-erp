# Machine Registry and Preventive Maintenance — Design

**Date:** 2026-12-26  
**Status:** Approved implementation scope; implementation details below.

## Intent

Give every factory machine one canonical, permanent identity in Master Data. Its printed QR code opens the same machine record throughout its life, including its specifications and Maintenance-owned history. Admin controls machine master information; Maintenance personnel record operational work.

## Approved requirements

- Every machine has a permanent, unique QR code that opens its machine record and maintenance history.
- The machine record includes identification/specifications, breakdown and repair history, spare parts used, photos/documents, maintenance schedules and inspection records.
- Technicians may add operational/repair records. Admin controls machine master information.
- Maintenance owns breakdown reporting, technician assignment, repair progress, machine tests and closure. Warehouse remains the sole owner of spare-part stock and movements.
- Production uses Maintenance's read-only machine-availability lookup; an unresolved breakdown blocks a Production stage.

## Approaches considered

1. **Keep free-text machine references in Maintenance.** Smallest change, but creates duplicate identities, cannot guarantee a permanent QR, and makes machine history fragile when a reference is mistyped. Rejected.
2. **Master Data-owned machine registry with Maintenance-owned operational records.** One canonical machine identity/QR and specifications; Maintenance references the immutable machine ID while retaining the old text reference for legacy records. Schedules, inspections, breakdowns and repair history remain Maintenance-owned. Chosen because it preserves module ownership and existing records.
3. **Create a separate Asset Management module.** Could eventually support many asset classes, but adds a new module and permissions before the factory needs them. Rejected as unnecessary scope.

## Data model

### Master Data: master_machines

- UUID primary key.
- machine_code (unique case-insensitive, immutable after creation), name, machine_type.
- Optional manufacturer, model number, serial number, installation date and location description.
- Specification notes.
- active flag for administrative deactivation; no hard delete.
- Opaque random UUID qr_payload, unique and immutable. No reissue/rotation endpoint: the QR is permanent.
- Created/updated actor, timestamps and optimistic version.

The QR payload is an opaque lookup token, not a machine code or permission token. Resolving it still requires an authenticated Maintenance read permission.

### Maintenance-owned records

- Add nullable machine_id FK to maintenance_breakdowns; retain machine_reference as a snapshot and for legacy text-only rows.
- maintenance_preventive_schedules: machine, title/instructions, positive interval_days, next due date, active state and audit/version metadata.
- maintenance_preventive_inspections: immutable schedule/machine reference, performer, performed time, result (PASS/FAIL), notes and due-date snapshot.
- A passing inspection advances the schedule due date by its configured interval. A failed inspection remains visible and blocks Production use until a later passing inspection is recorded for that same schedule.
- Existing breakdowns remain valid with machine_id = NULL; no guessed backfill from free-text references.

## API and permissions

- Master Data machine create/list/update uses existing master:read and master:write permissions. The existing Admin-only grants remain unchanged. Machine code and QR payload cannot be changed after creation.
- Maintenance machine directory and QR resolution use existing maintenance:read, allowing Maintenance technicians to open records without granting broad master:read.
- Schedule creation/update uses a new maintenance:schedule:manage permission granted to Admin only.
- Inspection recording uses existing maintenance:work; no broad role grants.
- A new breakdown may reference a registered active machine by ID; legacy text-only reporting remains supported.
- QR resolution returns machine master details and a bounded Maintenance history view; spare-part balances are not copied from Warehouse.

## Safety and compatibility

- Machine master records are deactivated, never deleted. Machine codes are immutable to preserve Production/maintenance history.
- QR payloads are random and permanent; a QR scan never bypasses authentication or authorisation.
- A deactivated registered machine and a machine with an unresolved failed preventive inspection are unavailable to Production. Existing legacy unregistered machine references retain their current behaviour.
- Failed inspections are cleared only by a later passing inspection for the same schedule; disabling a schedule does not erase a failed result.
- Existing breakdowns and their text references are preserved; no inferred machine matching or data migration/backfill.
- Warehouse remains the authority for spare-part issue/reversal. Maintenance only displays linked movement history.
- No database engine, application stack, network architecture, existing department role or existing workflow is changed.

## Explicitly not included in this increment

- Binary photo/document upload and storage. The repository has no file-storage subsystem; choosing database binary storage versus a local file store affects backups and off-site synchronisation. The machine record will expose this as a remaining implementation gate rather than pretending a metadata-only attachment is a stored file.
- Automatic machine procurement, depreciation, calibration, IoT/telemetry, machine cost accounting or predictive maintenance.
- Automatic breakdown creation from a failed inspection; the inspection itself blocks Production and remains visible for Maintenance follow-up.

## API surface

- GET/POST /api/masters/machines
- PUT /api/masters/machines/{id} (master fields only; code and QR immutable)
- GET /api/maintenance/machines
- GET /api/maintenance/machines/qr/{payload}
- GET/POST /api/maintenance/machines/{id}/schedules
- PUT /api/maintenance/schedules/{id}
- POST /api/maintenance/schedules/{id}/inspections
- Existing breakdown endpoints accept a registered machineId while retaining legacy machineReference.

## Client behaviour

- Master Data gains a Machines section. Admin can create/edit/deactivate machine master information and display/print its permanent QR.
- Maintenance gains a machine directory and QR lookup. Android uses the existing camera scanner; Windows can use the existing USB keyboard-wedge scanner through a QR payload field. The machine view shows master information, breakdown/repair history, Warehouse-linked spare-part usage, preventive schedules and inspection outcomes.
- Maintenance users can record inspections. Admin can manage schedules. No new client permission is inferred.

## Verification and rollout

- Add backend integration/migration tests and Flutter model/widget tests.
- Do not run tests or trigger CI while the user's CI-credit deferral remains in force. Do not apply V28 to any live/local database, merge or deploy.
- Before enabling the registry in factory operations, Admin must enter verified machine data and print/affix the permanent QR labels. No machine rows are guessed or seeded.
- Revisit binary photo/document storage as a separate explicit design decision.
