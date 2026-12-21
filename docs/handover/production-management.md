# Production Management — Handover

**Branch:** `feature/production-management-java`  
**Base:** `feature/employee-user-management-java` baseline commit `7f374200faa262ad8c46b185b00a94e896a1ca3f`  
**Status:** Initial backend/schema implementation committed; automated verification not yet observed.

## Implemented

- Additive PostgreSQL migration `V4__production_management.sql` creates Job Cards, combined corrugated WIP balance and movement ledger, stage records, bundle records, rework records and Admin-only Production permissions.
- Job Cards preserve external Sales Order references, specification version/snapshot, planned quantity/unit and material-readiness state.
- Production stage records are dated by actual operation date and retain machine, shift, authenticated operator, input/output/wastage and unit.
- Corrugated WIP uses one combined balance per Job Card. Receipt and printing/slotting issue create separate movement rows; issue is performed under a pessimistic row lock and rejects negative balance.
- Stage routing checks for the preceding standard stage record. Printing/slotting is a combined stage and gluing follows directly.
- Bundles enforce 25 boxes per bundle.
- Rework records preserve original Job Card, defect/hold reference, quantity, pass number and external Quality disposition reference.
- Service writes record audit events.
- REST API: create/list Job Cards, mark material readiness, receive/issue/read corrugated WIP, create/list stage runs, create/list bundles and create/list rework.
- Production permissions are seeded to ADMIN only. No employee/inspector/operator permissions were silently granted.

## Verification status

- Added `ProductionRulesTest` covering routing, WIP arithmetic, negative WIP rejection, bundle size, completion-gate predicate, actual operation date, quantity reconciliation and rework traceability.
- Added a GitHub Actions workflow targeting Java 25 and PostgreSQL 19 with Flyway enabled against a disposable CI database.
- **Not verified yet:** Maven compile/test, PostgreSQL migration execution, API integration/security tests and CI run status. The GitHub Actions run lookup returned no runs for the latest branch commits. Do not report tests or migration as passing.
- The local/production database was not touched; application Flyway remains disabled by default.

## Known limitations / next engineering work

1. Add integration tests for the production migration, API permissions, WIP transaction rollback/concurrency, audit events and external-reference behaviour.
2. Review stage routing for partial runs and approved exceptions; current prerequisite rule requires a prior stage record, but does not model quantity lineage between individual partial runs.
3. Add controlled linked WIP reversal/adjustment API; schema supports movement types, but service endpoint is not yet implemented.
4. Add full Job Card completion service only when Quality disposition integration can be safely referenced; do not allow Production to write Quality outcomes.
5. Validate quantity units and machine/shift/employee references when owning modules are integrated. They are intentionally external references today.
6. Add Flutter Windows/Android Production screens only after API verification and after the separate module branches are integrated under the agreed integration process.
7. Resolve migration ordering when merging module branches: this branch adds V4 while the parallel Quality/Purchase branches have independently used V2 and Sales V3. Do not merge blindly; reconcile migration versions in the integration branch.
8. Review error mapping: current service validation exceptions should be mapped to suitable 400/404/409 responses rather than exposing generic server errors.
9. Add a proper Job Card completion gate requiring all mandatory stage records, quantity reconciliation and Quality clearance.

## Files

- Design: `docs/superpowers/specs/2026-12-21-production-management-design.md`
- Plan: `docs/superpowers/plans/2026-12-21-production-management.md`
- Migration: `apps/api/src/main/resources/db/migration/V4__production_management.sql`
- Test: `apps/api/src/test/java/com/factoryerp/production/domain/ProductionRulesTest.java`
- CI: `.github/workflows/production-management-ci.yml`
