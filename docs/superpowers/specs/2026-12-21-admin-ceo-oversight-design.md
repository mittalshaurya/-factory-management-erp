# Admin & CEO Oversight — Design

**Date:** 2026-12-21  
**Branch:** `feature/admin-ceo-oversight-java`  
**Status:** Admin dashboard foundation proposal. Existing Admin summary and permissions are reused. CEO-specific access and KPIs remain blocked on the open decisions in the canonical requirements. No new database schema or role grants are included.

## 1. Goal and module boundary

Provide the Admin with a dependable operational overview and recent-change visibility across the ERP, then expose CEO-specific dashboards only after the CEO's exact data scope and permitted actions are agreed.

This capability is cross-cutting. It must consume data from the owning modules and must not create duplicate departmental records, balances or workflows.

## 2. Approved requirements

- Admin has system-wide view/edit authority and system-wide override authority. Every edit and override is attributable and audited.
- CEO is a separate person with a separate login, not another Admin account.
- The CEO dashboard is intended to be interactive and to provide overall factory performance, department information, detailed records and authorised actions.
- CEO KPIs, precise drill-down scope and exact action permissions remain open in the canonical requirements.
- User accounts are individual. Department assignment alone does not imply permission.
- Admin delegates are action-specific, revocable and auditable.

## 3. Existing implementation baseline

The Employee/User feature branch already contains:

- `GET /api/admin/dashboard/summary`, returning active/archived employees, enabled accounts and today's attendance.
- Existing `employee:read` and `audit:read` permissions. V1 seeds those permissions to ADMIN; EMPLOYEE receives neither.
- A central `audit_events` table/service and entity-specific audit-history endpoint.
- A Flutter POC Admin summary screen in `poc/flutter-client/`.

This branch extends the Admin view without changing the Employee module's data model or adding a duplicate audit store.

## 4. First independent increment — Admin operational overview

The first increment is deliberately safe and read-only:

1. Preserve the existing employee/attendance summary contract.
2. Add an Admin dashboard activity feed backed by the central append-only audit log.
3. Display only safe event metadata: action, entity type, opaque entity ID, actor username, reason and timestamp. Do not include before/after JSON snapshots or employee contact/address fields in the dashboard feed.
4. Bound the feed size on the server (default 20, maximum 50); sort newest first.
5. Require the existing `audit:read` permission for the activity endpoint. Do not create a new permission, role, department grant or shared login.
6. Keep audit detail drill-down subject to the existing entity-specific audit endpoint and its permission checks.
7. Use the existing Flutter POC only; do not modify the production client.

### Proposed API

- `GET /api/admin/dashboard/activity?limit=20`

Response shape:

- `items[]`: `id`, `action`, `entityType`, `entityId`, `actor`, `reason`, `occurredAt`.
- `limit`: effective server-applied limit.

The feed intentionally omits `beforeData` and `afterData`, which remain available only through the authorised audit detail workflow.

## 5. Future operational overview integration

Departmental metrics should be supplied by read-only adapters from the owning module APIs/services after integration. The dashboard must not query tables owned by unfinished branches or invent totals.

Planned sections, once source contracts are stable:

- Sales: open orders, due/overdue orders and approved dispatch requests.
- Purchases: open purchase orders and outstanding receipts.
- Warehouse: available/held stock, reservations, movement exceptions and stocktake variance.
- Production: active Job Cards, stage progress, WIP and output/waste/rework.
- Quality: pending special attention, failed/held inspection and calibration exceptions.
- Maintenance: open breakdowns, machine availability and awaiting operational tests.
- Dispatch: shipments awaiting checks/loading, in-transit updates and delivery exceptions.

These are proposed candidates, not confirmed CEO KPIs. Counts must be sourced from the owning module and clearly carry an as-of time. A missing provider must be shown as unavailable/not integrated, never as a zero count.

## 6. CEO boundary — not enabled in this increment

The CEO must have a separate account and a distinct permission profile. This design does not grant CEO any Admin permission, copy the Admin role, or assume read/write access to every module.

Before enabling CEO pages or API access, the user must confirm:
- which department data and detailed records CEO may view;
- which actions CEO may take versus only request/approve;
- whether any employee personal information is visible;
- which initial operational KPIs are useful and their definitions;
- how CEO approval authority differs from Admin and named Admin delegates.

Until then, this branch is Admin-only. It must not create or seed a CEO role.

## 7. Security and data integrity

- Use existing individual account authentication and existing `audit:read` permission.
- Enforce permissions server-side; hiding a Flutter control is not authorisation.
- Never expose raw audit before/after snapshots in the overview feed.
- Do not add or alter database tables, roles or permissions in this increment.
- Do not query unfinished module tables, call unstable sibling APIs or introduce cross-module foreign keys.
- Do not use a dashboard metric to mutate stock/order/quality records. Operational actions stay within their owning module and existing approval rules.
- Respect server timestamps and display factory time in Asia/Kolkata.
- No hard delete, production deployment or local database migration.

## 8. Verification

- Admin can read the existing summary and recent activity.
- An EMPLOYEE account without `audit:read` receives 403 for the activity feed.
- The feed is newest-first and respects server-side limits (default 20, capped at 50).
- Response contains only safe metadata and never serialises before/after snapshots.
- An event is visible only after it has been committed to the central audit log.
- Existing entity-specific audit access remains permission-checked.
- All tests run against the existing model/disposable PostgreSQL CI service; no new migration is expected.
- Flutter POC analysis, widget/API tests and Windows/Android debug builds pass before claiming client verification.

## 9. Deferred work

CEO dashboard and permission profile, departmental metric adapters, delegated approval inbox, advanced reports/analytics, alerting, exports, offline dashboard cache and production client adoption are later slices. They must use approved source contracts and do not belong in this Admin-only increment.


## 10. Admin module independent boundary — 2026-12-23

This section records the implementation boundary reached after the initial dashboard activity feed. It does not change the approved operational baseline above.

### Admin-owned capabilities

- The Admin dashboard provides a summary from stable, authorised provider contracts. Existing Employee & User Management summary data remains available as the first provider.
- The recent activity feed and audit explorer use the central `audit_events` store and existing `audit:read` permission.
- The audit explorer supports partial action, record type and actor filters; exact entity ID; inclusive `from` and exclusive `to` timestamps; zero-based pagination; and a server page-size cap of 100 (default 20).
- The dashboard and explorer display safe metadata only: event ID, action, entity type/ID, actor, reason and occurrence time. They do not return raw before/after JSON snapshots.
- Admin account creation, enable/disable and password reset remain in the existing Employee & User Management account-administration surface. Do not create a second account store or password-management flow.

### System-wide authority and ownership rule

Admin's approved system-wide view/edit/override authority is enforced by the backend, not by hiding or showing client controls. Each module must register its permissions and grant the Admin role the required module permissions as part of its permission-seed/migration work.

Admin must not directly update another module's tables or bypass that module's validation. A privileged Admin action must be routed through the owning module's service/command boundary. The owner module validates its own state transition, commits the change and central audit event together, and returns the resulting state. This preserves Warehouse stock ownership, Quality decision ownership, Production records and Dispatch shipment rules.

A module that has not supplied a stable read or command contract is shown as unavailable/not integrated. The Admin dashboard must never report a missing provider as a zero value.

### Approved workflows awaiting their owner contracts

- Employee post-window corrections: Employee & User Management owns the source record and correction request. Admin reviews the requested fields/reason and makes the approval decision. The approved one-hour correction window, scoped 30-minute unlock, rejection/retry limit and history rules remain the workflow requirements; they are not replaced by a generic Admin database update.
- Immediate resubmission notification and end-of-day change report: the audit feed is not a substitute for the approved notification/report workflow. These require a stable source-module event contract and an approved persistence/delivery design.
- Quality secondary-inspection overrides, partial-dispatch approvals and other operational overrides remain routed to the owning module's validated commands; Admin does not write Quality, Warehouse or Dispatch records directly.
- Admin delegates remain action-specific, revocable and auditable. Delegate assignment and enforcement must not be implemented as a broad shared Admin login.

Any new notification/outbox, correction-request or delegation persistence schema must be separately designed and approved before a migration is introduced. No such table or migration is added by this independent foundation.

### CEO remains a separate decision gate

The CEO is a separate account from Admin. Exact CEO record visibility, employee personal-data visibility, dashboard KPI definitions and action/approval permissions remain unconfirmed. No CEO role, permission grant or account is seeded by this work. Do not infer that CEO is read-only or equivalent to Admin.

### Independent Admin acceptance boundary

The independent Admin foundation is ready for module integration when:
1. Admin authentication and permission checks use the shared individual-account model.
2. Admin summary and recent activity work without querying unfinished department tables.
3. Audit search is server-paginated, bounded and permission-protected.
4. Audit results exclude before/after snapshots and other unapproved sensitive fields.
5. Admin's future write/override paths use owning-module commands and central audit records rather than direct cross-module table updates.
6. Missing departmental providers are explicitly unavailable/not integrated.
7. CEO access, notifications, correction approvals and delegated permissions remain isolated as documented decision/integration gates until their source contracts are approved.

The current implementation covers the summary/activity baseline and the audit explorer API/POC screen. Do not mark the whole Admin module release-complete until the relevant automated checks pass and the deferred workflows above have their approved integration contracts.
