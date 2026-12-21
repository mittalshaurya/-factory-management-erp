# Repairs & Maintenance — Module Design and Handover

**Status:** Approved department scope; independent domain slice in progress. Persistence schema, REST routes, role grants and client screens are not yet implemented.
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

This branch implements only the standalone breakdown lifecycle as a pure Java domain component:

- Report a breakdown against an opaque machine reference.
- Assign a technician once. Reassignment is disabled until its operating rule is approved.
- Permit only the assigned technician to start repair.
- Record a machine test. A failed test keeps the breakdown open; a passing test closes it.
- Preserve an ordered, immutable event history for every transition.
- Calculate downtime from report time to closure, or to a supplied observation time while still open.

The component deliberately has no JPA annotations, repository, migration or API controller. This keeps the lifecycle testable without inventing a database schema or depending on unfinished Employee, Machine or Warehouse tables.

## 4. Deferred work and integration gates

### Warehouse / spare parts — hard dependency

Maintenance may record which spare part was actually used, by whom and in what quantity, but the authoritative deduction must be a Warehouse-owned stock movement. The Stock chat has not supplied a stable API/command contract in the shared project record yet.

Before implementing actual spare-parts posting, the final integration work must agree:
- the stable item reference and unit of measure;
- the Warehouse command/API for a technician-confirmed consumption;
- availability/insufficient-stock response and idempotency key;
- how the maintenance record links to the resulting stock movement;
- whether a part can be recorded before posting and how rejected postings are resolved.

Until then, do not decrement stock, show a locally calculated stock balance, create a spare-parts balance table or send a guessed API call. Low-stock alerts must also come from the Warehouse owner.

### Employee / account identity

Use the authenticated principal for the actor on each API request. Store external employee references only where a durable assignment/report link is needed. Do not accept a client-supplied actor identity as proof of permission.

### Machine master data

Use an opaque machine reference in the Maintenance boundary until the Master Data chat publishes the canonical machine identifier and lookup contract. Do not add a duplicate machine table or machine-status column. A successful maintenance test can later emit a machine-operational event through the agreed integration boundary.

### Preventive maintenance

Service plans, schedules, due dates and service history are in scope, but their recurrence basis and maintenance-form fields are not yet confirmed. Keep them as design work until the user approves the required fields and schedule behaviour. Do not assume a time interval, running-hours meter or automatic machine lockout.

## 5. Proposed API surface (not implemented)

Routes are proposals only and must be reconciled with the shared API/security conventions before implementation:

- `POST /api/maintenance/breakdowns` — report a breakdown.
- `GET /api/maintenance/breakdowns?status=&machineRef=&from=&to=` — search breakdowns.
- `GET /api/maintenance/breakdowns/{id}` — view details and event history.
- `POST /api/maintenance/breakdowns/{id}/assignment` — assign a technician.
- `POST /api/maintenance/breakdowns/{id}/repair-start` — start repair.
- `POST /api/maintenance/breakdowns/{id}/machine-test` — record operational / not-operational test outcome.
- Future: service plans, preventive schedule, service history and spare-parts usage linked to Warehouse.

The server must derive the reporter/acting technician from the authenticated identity, validate all state transitions and emit shared audit events.

## 6. Proposed permissions (not added)

Candidate permission names for review: `maintenance:read`, `maintenance:report`, `maintenance:assign`, `maintenance:work`, `maintenance:plan`. These are not seeded or granted in this branch. Role-to-permission mapping must use the shared Employee/User access-control model; Admin retains the approved system-wide access.

## 7. Database and migration status

No Maintenance tables, JPA entities, Flyway migration, permission seed or local database changes have been created. The exact schema requires explicit approval before persistence code is added. The user's existing Flyway setting remains disabled by default; no local migration has been run.

## 8. Verification plan

- Unit tests for valid transitions, failed/repeated machine tests, assigned-technician enforcement, monotonic event times, immutable event history and downtime.
- Later disposable-PostgreSQL integration tests for the approved migration, transactional transitions, audit history and uniqueness/concurrency rules.
- API tests for permission boundaries and actor attribution.
- Android/Windows checks for the Maintenance screens once the client contract is agreed.
- Cross-module tests only after the Stock, Employee and Machine master interfaces are published.

## 9. Current checkpoint

- Created `feature/maintenance-management-java` from `feature/employee-user-management-java`; no other module branch is modified.
- The first domain slice is intentionally independent of database persistence and all unfinished cross-module interfaces.
- The next hard gate is approval of the Maintenance persistence schema before JPA entities, Flyway migration or persistent endpoints are added.
- Warehouse consumption and machine-master integration remain explicit later dependencies, not assumed implementations.
