# Admin & CEO Oversight — Engineering Handover

**Project:** Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Branch:** `feature/admin-ceo-oversight-java`  
**Base:** `feature/employee-user-management-java`  
**Design:** `docs/superpowers/specs/2026-12-21-admin-ceo-oversight-design.md`  
**Plan:** `docs/superpowers/plans/2026-12-21-admin-ceo-oversight.md`  
**Canonical requirements:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)

## Scope selected

This is the remaining cross-cutting Admin/CEO oversight capability. The operational module branches remain independent. Dispatch has its own active branch and policy implementation; this branch does not modify Dispatch or any other department module.

The first implemented slice extends the existing Admin dashboard with a safe read-only recent audit activity feed. CEO-specific access is deliberately not enabled because the exact data visibility, action permissions and KPI definitions remain open in the canonical requirements.

## Existing foundation reused

- Existing Admin summary endpoint: `GET /api/admin/dashboard/summary`.
- Existing central `audit_events` table, `AuditEventRepository` and `AuditService`.
- Existing V1 permission `audit:read`, assigned to ADMIN in the Employee/User baseline; no employee grant is added.
- Existing Flutter POC Admin summary page under `poc/flutter-client/`.

## Files added or changed

**Design and plan**
- `docs/superpowers/specs/2026-12-21-admin-ceo-oversight-design.md`
- `docs/superpowers/plans/2026-12-21-admin-ceo-oversight.md`

**Backend**
- `apps/api/src/main/java/com/factoryerp/admin/AdminDashboardActivityController.java`
- `apps/api/src/main/java/com/factoryerp/audit/AuditEventRepository.java` — added a bounded newest-first query.
- `apps/api/src/test/java/com/factoryerp/admin/AdminDashboardActivityIntegrationTest.java`

**Flutter POC**
- `poc/flutter-client/lib/api/erp_models.dart` — safe activity/feed models.
- `poc/flutter-client/lib/api/erp_api_client.dart` — activity API method with client-side 1–50 bound.
- `poc/flutter-client/lib/screens/admin_dashboard_page.dart` — recent activity section.
- `poc/flutter-client/lib/app_localization.dart` — English/Hindi labels.
- `poc/flutter-client/test/erp_models_test.dart` — activity parser tests.
- `poc/flutter-client/test/erp_api_client_test.dart` — activity API client test.
- `poc/flutter-client/test/admin_dashboard_page_test.dart` — dashboard widget test.

**CI**
- `.github/workflows/admin-ceo-oversight-ci.yml`
- `.github/workflows/flutter-client-poc.yml` — enabled push validation for this isolated branch.

## API contract

`GET /api/admin/dashboard/activity?limit=20`

Returns:
- `limit`: server-applied limit (default 20, minimum 1, maximum 50).
- `items[]`: `id`, `action`, `entityType`, `entityId`, `actor`, `reason`, `occurredAt`.

The activity feed intentionally does not include `beforeData` or `afterData`. Detail snapshots remain behind the existing entity-specific audit-history endpoint and its permission checks. The endpoint requires `audit:read`; no new role, permission seed or database migration is introduced.

The existing Employee dashboard summary endpoint is unchanged. The Flutter POC renders the feed metadata and refreshes it with the summary.

## Verification status

- Initial CI attempt [run 50764261241](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50764261241) failed during test compilation because the new test imported `MockMvcRequestBuilders` from the wrong Spring package. It did not reach the missing-endpoint assertion. The import was corrected in commit `7af91ffc0748cf0f03c1459c6fe998680f678898`.
- Follow-up Admin API CI [run 50764716006](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50764716006) was queued at the last check for commit `333dcd5d05e89e51360386d3156cf637b676659b`. Do not report it as passed until its job completes successfully.
- Follow-up Flutter POC CI [run 50764715971](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50764715971) was queued at the last check for the same commit. Do not report Windows/Android builds as passed until the workflow completes.
- No local or production database was accessed. No migration was added or applied.
- No production Flutter client, live module adapter, CEO account, role, permission or dashboard KPI was added.

## CEO decision gate

The approved baseline says the CEO must have a separate account and an interactive dashboard. However, exact detail-record visibility, employee personal-data visibility, department access and action/approval permissions are not confirmed. This branch does not create or seed a CEO role or treat CEO as Admin.

Before enabling CEO access, ask the user to define the permitted actions separately. Dashboard metrics from Sales, Purchases, Warehouse, Production, Quality, Maintenance and Dispatch must later come from their owning modules' stable contracts. A missing metric provider must display as unavailable/not integrated, never as zero.

## Resume checklist

1. Fetch the current branch head and inspect the latest Admin API and Flutter POC CI runs.
2. Fix any reported compile/test/widget/build failures and rerun CI on the new head.
3. Update this handover with exact passing run links and any remaining limitations.
4. Add read-only metric adapters only after their source module contracts are stable.
5. Resolve CEO action and record visibility through one concise user question at a time.
6. Update the canonical Notion requirements page with verified progress; do not create a duplicate project page.


## Progress update — 2026-12-23

### Current branch additions

- Added `GET /api/admin/audit/events` with action, entity type, exact entity ID, actor and time-window filters.
- Pagination is zero-based; default size is 20 and server maximum is 100. Results sort by occurrence time and event ID newest-first.
- The endpoint reuses `AuditEventRepository`, loads the actor with an entity graph, and serialises metadata only. `beforeData` and `afterData` are not returned.
- Added backend integration cases for filter combinations, paging, employee permission denial, invalid page/time range and sensitive-snapshot exclusion.
- Added `AdminAuditExplorerPage`, typed response model, API-client method, Home navigation guarded by `audit:read`, and a Flutter widget/API test.
- Updated the Admin CI workflow to apply V1 to its disposable PostgreSQL 19 database before the Spring integration suite. Updated the dashboard activity widget test to bring lazy list content into view.

### Verification status and caveats

- Previous Admin API CI run `50764716006` failed because the Admin test class started before the separate Flyway migration test had created `audit_events`. The six Employee/User integration tests and the PostgreSQL 19 migration test themselves passed in that run. The workflow now applies V1 in a separate step before running the full test suite.
- Previous Flutter POC CI run `50764715971` passed source analysis but failed the Admin dashboard widget test because the recent-activity list item was not scrolled into the lazy list's viewport. The test now scrolls to the heading and activity item before asserting.
- Later workflow status/log retrieval did not provide a usable test report. Treat the current Admin API and Flutter results as **unverified**, not passed.
- No production or local database was accessed. No migration was applied to the user's database. No production client or release was created.

### Integration boundary

The Admin foundation must not implement operational overrides through direct table updates. The owning module validates/commits its own command and records the central audit event. The Employee module owns post-window correction requests; the Admin surface owns the review decision once that source contract is stable. Notification inbox/daily-report persistence and delegated authority require an approved schema before implementation. CEO visibility/actions remain open; do not create CEO permissions or accounts.

## 2026-12-26 — Production Manager account role assignment

- Added an Admin-only account role catalogue and role-change endpoint. Admin can assign an existing employee login to the new `PRODUCTION_MANAGER` role without creating a duplicate account.
- Role changes are audited and increment the account authentication version, invalidating existing sessions so the new permissions take effect on the next sign-in.
- Administrator accounts cannot be changed through this ordinary role-assignment path; the ADMIN role is excluded from assignable role choices.
- The Production Manager role receives Production read access and the dedicated Sales Order cancellation decision permission only; it does not inherit Production job-card management or other permissions.

## 2026-12-26 — Consolidated CEO factory dashboard

- Added read-only `GET /api/admin/dashboard/operations` with Sales Order and delivery outcomes, Sales Dispatch Requests, overdue Sales Orders, Purchasing and overdue outstanding PO lines, Production Job Card statuses/output/wastage/WIP/buffer jobs, Dispatch statuses and recent transporter/vehicle/driver assignment snapshots, Warehouse on-hand/reservations grouped by item type and base unit, latest Quality dispositions, Maintenance breakdown statuses, and recent audit event count.
- Warehouse quantities are grouped by base unit; unlike units are not added together.
- Selling prices, purchase valuation, material/labour costing and profitability are not available from the current approved Sales/Purchase records. Dashboard explicitly reports financial summary as unavailable rather than inventing totals.
- V27 creates a read-only `CEO` role with dedicated dashboard summary, metadata-only activity and operations permissions only. No account is automatically assigned. Admin can assign the existing CEO login using the account role assignment screen; role changes are audited and invalidate existing sessions.
- Admin retains existing broad oversight access; CEO receives no write or approval permission from V27.


## Current integrated Admin / CEO dashboard status — 2026-12-26

The earlier CEO decision gate above records the initial Admin-only design. The current source candidate includes a proposed read-only CEO dashboard access increment. The dashboard UI/API work is source-only; the exact CEO data-visibility and role scope still require explicit approval before merge or migration application:

- Added `GET /api/admin/dashboard/operations`, a read-only consolidated aggregate view across Sales orders/delivery, Sales Dispatch Requests, Purchasing/Goods Receipts, Production Job Cards/stages/wastage/WIP/buffer stock, Dispatch shipment/delivery and recent transport assignments, Warehouse on-hand/reservations, latest Quality finished-box dispositions, Maintenance breakdown status and recent audit activity. Maintenance preventive health is now included through its owner port: active machines, active/due/overdue schedules, unresolved failed inspections and recent PASS/FAIL outcomes.
- Warehouse on-hand/reservation totals are grouped by item type and base unit; unlike units are not added together.
- Financial summary is explicitly `NOT_AVAILABLE` because approved selling prices, purchase valuation and reconciled material/labour costs are not in the current records. No revenue or profit is estimated from quantities.
- Proposed V27 adds a `CEO` role with only three dedicated read-only dashboard permissions: summary aggregates, bounded metadata-only activity feed and consolidated operations. The proposal intentionally excludes `employee:read`, `audit:read`, and all module write/approval permissions. Admin receives the same dashboard permissions in addition to its existing grants.
- The dashboard menu is visible only to Admin/CEO accounts with the dedicated operations-read permission. The dashboard uses the existing summary/activity endpoints plus the new operations endpoint.
- No CEO account is created or assigned automatically. Admin must assign an existing employee login through the audited role-assignment workflow after confirming the correct person.
- V27 is source only: no database migration was applied, no merge/deployment occurred, and tests/builds/CI remain unrun under the current CI-credit deferral.
