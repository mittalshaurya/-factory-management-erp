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
