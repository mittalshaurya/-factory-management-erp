# Repairs & Maintenance — Module Design and Handover

**Status:** Breakdown persistence and secured API slice implemented on the feature branch; Java 25/PostgreSQL CI verification pending. Preventive maintenance, parts posting and client screens remain deferred.
**Branch:** `feature/maintenance-management-java`
**Base:** `feature/employee-user-management-java`
**Requirements source:** Notion — Factory Management Software — Requirements & Decisions.
**Module boundary:** Maintenance owns breakdowns, repair/service history, preventive-service records and maintenance-side usage records. It does not own employee identities, machine master data or stock balances.

## 1. Purpose

Provide one auditable maintenance workflow for machine breakdowns and scheduled service. The first vertical slice covers reporting, technician assignment, repair start and machine testing. A breakdown is not closed merely because repair work was marked complete: the assigned technician must test the machine and confirm that it is operational.

## 2. Approved scope and ownership

### Approved breakdown workflow

1. An operator reports a machine breakdown.
2. The Maintenance team is notified.
3. A technician is assigned.
4. Repair work starts.
5. Spare parts actually used are recorded.
6. The machine is tested.
7. The breakdown closes and the machine is treated as operational only after technician confirmation.

### Maintenance screens identified on the Miro board

- Breakdown list and breakdown reporting.
- Machine and downtime details.
- Repair status and technician assignment.
- Service plans, preventive-maintenance schedule, next service due and service history.
- Spare parts, parts-in-stock visibility, low-stock alerts and parts used per machine.
- A dedicated Maintenance Android interface.

The detailed preventive-maintenance cadence, meter-reading rules, required fields, escalation thresholds and notification delivery are not specified. Do not invent them.

### Ownership boundaries

- **Employee & User Management:** owns employee/account records and identity. Maintenance receives the authenticated actor and opaque employee references; it must not create another employee or login model.
- **Master Data / Warehouse / Stock:** owns machine/item master data where assigned, authoritative stock balances, locations and all stock movements. Maintenance must not create a parallel machine catalogue or inventory ledger.
- **Quality:** owns inspection outcomes and quality holds. Maintenance does not close or override a Quality disposition.
- **Admin:** existing system-wide Admin access/override and audit requirements continue to apply through shared security. No maintenance-specific override bypass is introduced here.

## 3. First implementation slice

This branch implements the breakdown lifecycle as a pure Java domain component and a database-backed, permission-protected API:

- Report a breakdown against an opaque machine reference.
- Assign a technician once. Reassignment is disabled until its operating rule is approved.
- Permit only the assigned technician to start repair.
- Record a machine test. A failed test keeps the breakdown open; a passing test closes it.
- Preserve an ordered, immutable event history for every transition.
- Calculate downtime from report time to closure, or to a supplied observation time while still open.

The original pure Java lifecycle remains independently testable. The approved persistence slice now stores breakdown state and append-only event history in Maintenance-owned tables. Machine identity remains an opaque reference; technician identity references the shared Employee table, and event actors reference shared User Accounts.

## 4. Deferred work and integration gates

### Warehouse / spare parts — implemented source contract

The Maintenance-to-Warehouse issue contract is now implemented on `integration/full-erp` without adding a Maintenance spare-parts table or a second stock balance.

- Maintenance exposes available Quality-accepted reel balances through a read-only Warehouse port; the Maintenance Technician role does not receive `warehouse:read` or `warehouse:write`.
- The assigned technician can record a part used only while the related breakdown is `IN_PROGRESS`. The server derives the actor from the authenticated principal and verifies that the employee is the assigned technician.
- Warehouse posts the immutable `ISSUE` movement with source system `MAINTENANCE_BREAKDOWN` and source record ID equal to the Maintenance breakdown ID. The movement records item, reel, location, quantity, reason, actor and timestamp.
- Warehouse enforces accepted-reel status, available balance, item/reel locking, idempotency and FIFO by default. A non-FIFO reel requires a recorded override reason.
- Maintenance exposes the Warehouse movement history for the breakdown. Warehouse Admin can reverse an original Maintenance spare-part issue through a linked immutable `REVERSAL` movement.
- Maintenance state-changing actions use a locked breakdown read so spare-part posting cannot race a successful machine test/closure.

No Maintenance-owned spare-parts balance or consumption table is created. Low-stock alerts must continue to come from the Warehouse owner.

Remaining data-quality gate: Master Data has not approved a controlled item category for spare parts. The available-reel lookup currently returns accepted active-item reels across active locations; operators must select the correct spare part. Do not treat category filtering as implemented or production-ready until Master Data publishes that classification contract.

### Employee / account identity

Use the authenticated principal for the actor on each API request. Store external employee references only where a durable assignment/report link is needed. Do not accept a client-supplied actor identity as proof of permission.

### Machine master data

Use an opaque machine reference in the Maintenance boundary until the Master Data chat publishes the canonical machine identifier and lookup contract. Do not add a duplicate machine table or machine-status column. A successful maintenance test can later emit a machine-operational event through the agreed integration boundary.

### Preventive maintenance

Service plans, schedules, due dates and service history are in scope, but their recurrence basis and maintenance-form fields are not yet confirmed. Keep them as design work until the user approves the required fields and schedule behaviour. Do not assume a time interval, running-hours meter or automatic machine lockout.

## 5. Implemented API surface

Implemented routes, using the existing API/security conventions:

- `POST /api/maintenance/breakdowns` — report a breakdown; reporter comes from the authenticated account.
- `GET /api/maintenance/breakdowns?status=&machineReference=` — list recent records, optionally filtered by status or machine.
- `GET /api/maintenance/breakdowns/{id}` — view details and event history.
- `POST /api/maintenance/breakdowns/{id}/assignment` — assign an active employee in the Maintenance department.
- `POST /api/maintenance/breakdowns/{id}/repair-start` — assigned technician starts repair.
- `POST /api/maintenance/breakdowns/{id}/machine-test` — assigned technician records an explicit pass/fail outcome.
- `GET /api/maintenance/breakdowns/spare-parts/available` — read available accepted Warehouse reels through the Maintenance port.
- `GET /api/maintenance/breakdowns/{id}/spare-parts` — read Warehouse issue/reversal history for a breakdown.
- `POST /api/maintenance/breakdowns/{id}/spare-parts` — assigned technician records a physical spare-part issue while repair is in progress.
- `POST /api/warehouse/maintenance-spare-parts/{breakdownId}/{movementId}/reverse` — Warehouse-authorised linked reversal.
- Future: service plans, preventive schedule and service history.

The server derives the reporter/acting technician from the authenticated identity, validates all state transitions and emits shared audit events.

## 6. Permissions and access

V2 seeds `maintenance:read`, `maintenance:report`, `maintenance:assign` and `maintenance:work`, and grants them to the existing ADMIN role. No EMPLOYEE role grants are added. The endpoints enforce these authorities server-side with method security. V3 creates a dedicated `MAINTENANCE_TECHNICIAN` role with only `maintenance:read` and `maintenance:work`. The existing Employee/User Management account-creation flow can assign this role by role code; the assigned employee must also be active and belong to the Maintenance department. Technician accounts cannot report breakdowns or assign technicians. Admin retains all four permissions. `maintenance:plan` is deferred until preventive-maintenance functionality is designed.

## 7. Database and migration status

Shaurya approved the Maintenance schema on 2026-12-21. Additive `V2__maintenance_management.sql` creates `maintenance_breakdowns` and `maintenance_breakdown_events`, indexes, status/time constraints and the four permission codes. Additive `V3__maintenance_technician_role.sql` creates the dedicated `MAINTENANCE_TECHNICIAN` role and grants only read/work permissions. It references existing `user_accounts` and `employees`; it does not create employee, account, machine or stock tables. `MaintenanceBreakdownRecord` and `MaintenanceBreakdownEvent` persist the lifecycle and immutable event trail. Flyway remains disabled by default (`ERP_FLYWAY_ENABLED=false`); this migration has not been applied to the user's local database.

## 8. Verification

The dedicated Java 25 Maintenance CI workflow is configured to run the Maven backend test suite against a disposable PostgreSQL 19 service, including domain and V1+V2+V3 migration tests. The migration test applies V1, V2 and V3, verifies both Maintenance tables, four Admin grants, zero Employee grants, exactly two technician grants (read/work), lifecycle constraints and migration idempotency. The first run (#8) failed during compilation because a duplicate EmployeeRepository interface was added under the employee.domain package; that duplicate has since been deleted and Maintenance now imports the canonical com.factoryerp.employee.repository.EmployeeRepository. No run has yet verified the corrected latest branch head. Check Actions before claiming tests or migration passed.



- Unit tests for valid transitions, failed/repeated machine tests, assigned-technician enforcement, monotonic event times, immutable event history and downtime.
- Later disposable-PostgreSQL integration tests for the approved migration, transactional transitions, audit history and uniqueness/concurrency rules.
- API tests for permission boundaries and actor attribution.
- Android/Windows checks for the Maintenance screens once the client contract is agreed.
- Cross-module tests only after the Stock, Employee and Machine master interfaces are published.

## 9. Current checkpoint

- Created `feature/maintenance-management-java` from `feature/employee-user-management-java`; no other module branch is modified.
- V2 schema, JPA persistence records, repository, transactional service and permission-protected breakdown endpoints are now present.
- Technician assignment requires an active employee in the MAINTENANCE department; only the assigned technician can start repair or record a test.
- Admin is granted the new permissions. EMPLOYEE grants remain intentionally absent pending an approved role mapping.
- A dedicated Maintenance Technician role was approved by the user on 2026-12-21. V3 adds the role with least-privilege read/work grants; account creation is still administered through the existing Employee/User Management workflow. CI run #22 previously remained queued; later commits add V3 and update migration tests. Check the newest Actions run before claiming tests green.
- Warehouse consumption and machine-master integration remain explicit later dependencies, not assumed implementations.


## Maintenance ↔ Warehouse spare-parts integration checkpoint — 2026-12-25

- Integrated branch: `integration/full-erp`.
- Added `WarehouseMaintenanceSparePartPort` and its Warehouse adapter. Maintenance does not access Warehouse repositories or mutate stock directly.
- Added Warehouse issue/history/reversal operations using the existing immutable movement ledger; source system is `MAINTENANCE_BREAKDOWN`. No new SQL migration or Maintenance schema was added.
- Added Maintenance endpoints for available accepted reels, per-breakdown usage history and assigned-technician spare-part issue.
- The assigned technician must be active in the existing Maintenance assignment and the breakdown must remain `IN_PROGRESS`. Machine-test closure and spare-part issue serialize on a locked breakdown record.
- Warehouse applies the existing accepted-reel, available-balance, FIFO and idempotency rules. FIFO overrides require a reason. Warehouse Admin owns linked reversals.
- Added the Maintenance Flutter screen, home navigation, API models/client methods, bilingual labels, and Java/Flutter tests.
- Tests, builds, migrations and deployments have not been run. Commits use `[skip ci]`; the source increment is unverified.
- The Flutter client is still a proof of concept. No Maintenance screen is physically validated on Windows/Android.
- Open gate: Master Data has not defined a controlled spare-parts item category; the reel selector currently lists all accepted active-item reels, so correct item selection remains operator-controlled.
