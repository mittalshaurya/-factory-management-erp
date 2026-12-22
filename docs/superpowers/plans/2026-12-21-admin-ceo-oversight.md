# Admin & CEO Oversight — Implementation Plan

**Date:** 2026-12-21  
**Branch:** `feature/admin-ceo-oversight-java`  
**Design:** `docs/superpowers/specs/2026-12-21-admin-ceo-oversight-design.md`  
**Base:** `feature/employee-user-management-java`

## Goal

Improve the existing Admin dashboard with a secure recent-activity feed and establish clear extension points for later module metrics. Do not implement CEO access until its exact data/action permissions and initial KPI definitions are confirmed.

## Constraints

- Keep this branch separate from all operational module branches.
- Keep Java 25 / Spring Boot 4.2.0 / Maven and existing PostgreSQL model.
- Do not add tables, migrations, new roles or permission grants in this increment.
- Preserve existing `/api/admin/dashboard/summary` behaviour.
- Use the central audit service/repository; never duplicate audit storage.
- Show only safe audit metadata on the dashboard; do not expose before/after snapshots.
- Use existing Admin permissions; EMPLOYEE must not gain audit access.
- Follow RED → GREEN → REFACTOR; add failing tests before production code.
- Keep Flutter changes inside `poc/flutter-client/`; production client remains untouched.
- Do not claim Android device, printer, offline or deployment verification from CI debug builds alone.

## Task 1 — Add failing Admin activity tests (RED)

Create:
- `apps/api/src/test/java/com/factoryerp/admin/AdminDashboardActivityIntegrationTest.java`
- focused unit tests if response mapping is separated into a service.

Test:
- Admin with `audit:read` can read the activity feed.
- EMPLOYEE without `audit:read` receives 403.
- Events are sorted newest first.
- Default page size is 20 and caller limit is clamped to 1–50.
- Actor is returned as username; no plaintext secrets, before/after snapshots or personal profile details are serialised.
- A committed central AuditEvent appears in the feed.
- Existing Admin summary contract is unchanged.

Run the test against the current implementation first and record the expected RED result (missing activity endpoint).

## Task 2 — Implement the read-only activity endpoint (GREEN)

Proposed files:
- Add `findTop50ByOrderByOccurredAtDesc` to `AuditEventRepository`.
- Add `AdminDashboardActivityController` and a small DTO/service under `com.factoryerp.admin`.
- Reuse `AuditEventRepository`; map only id, action, entity type/id, actor username, reason and timestamp.
- Require `audit:read` at the method/controller boundary.
- Clamp `limit` server-side (default 20, maximum 50).
- Add no SQL migration, table, role, permission or data seed.

Keep the response read-only. Do not expose `beforeData` or `afterData`.

## Task 3 — Extend the Flutter POC Admin dashboard

- Add typed activity response models and API client method.
- Add a recent-activity section with refresh/error/empty states.
- Show event action, entity type/reference, actor, reason and localised timestamp.
- Do not render before/after JSON or employee contact/address details.
- Preserve English/Hindi switching.
- Respect returned permission codes; API enforcement remains authoritative.

## Task 4 — Verify

- Run focused backend tests and the complete Maven suite in disposable PostgreSQL CI.
- Run Flutter formatting, analysis, widget/API tests, Windows debug build and Android debug APK build in CI.
- Confirm no schema/migration or local database changes.
- Review endpoint permission checks and safe response fields.
- Keep any incomplete CI result pending; report exact workflow status.

## Task 5 — Handover and future extension

Create `docs/handover/admin-ceo-oversight.md` with endpoint contract, files, exact tests/CI runs, security boundaries and next approval blocker.

Later module providers must source facts from their owning modules after integration. Until then, the Admin dashboard should not display guessed or fabricated Sales/Purchase/Warehouse/Production/Quality/Maintenance/Dispatch metrics.

## CEO access blocker

Before implementing a CEO login/dashboard or granting any additional permission, ask the user one concise question that resolves CEO data and action scope. The approved baseline says the CEO is a separate login and the dashboard is interactive, but exact KPIs, detailed-record visibility, employee-data visibility and authorised actions remain unconfirmed. Do not infer that CEO is Admin or view-only.


## Current progress — 2026-12-23

- Existing Admin summary and read-only activity feed remain unchanged.
- Added `GET /api/admin/audit/events` as a separate read-only Admin endpoint. It supports action, entity type, exact entity ID, actor and time-window filters with server-side pagination (default 20, maximum 100).
- The endpoint requires the existing `audit:read` permission and returns safe audit metadata only. It adds no database migration, table, role or permission grant.
- Added Flutter POC audit explorer screen and Home navigation entry for accounts with `audit:read`.
- Added backend integration coverage for filtering, pagination, permission denial, invalid ranges and snapshot exclusion, plus Flutter API/model/widget coverage.
- CI setup was corrected so the disposable PostgreSQL 19 database receives V1 before the Spring integration suite. The Admin dashboard widget test now scrolls the lazy activity list into view.
- Verification is pending; do not claim backend tests, Flutter tests or platform builds passed until a completed run on the current branch head is inspected.

## Next engineering boundary

1. Verify the current branch's backend and Flutter CI, fix any genuine compile/test regressions, and rerun.
2. Keep the current schema unchanged. Define the source-module contracts for employee correction requests, Admin notifications/daily report and module-owned override commands before implementation.
3. Implement Admin delegate persistence only after an approved schema and exact delegation/expiry/revocation rules are available.
4. Keep CEO-specific work blocked until the user confirms CEO visibility and actions.
