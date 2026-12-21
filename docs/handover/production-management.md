# Production Management — Handover

**Branch:** `feature/production-management-java`  
**Base:** `feature/employee-user-management-java` baseline commit `7f374200faa262ad8c46b185b00a94e896a1ca3f`  
**Status:** Initial backend and schema implemented; WIP reversal and disposable PostgreSQL integration coverage added. PR remains draft and must not be merged until parallel migrations are reconciled.

## Implemented

- Additive PostgreSQL V4 migration creates Job Cards, combined corrugated WIP balance and movement ledger, stage records, bundle records, rework records and Admin-only Production permissions.
- V5 adds a self-reference and unique partial index so each original WIP movement can have at most one linked reversal; a database check ensures only REVERSAL movements carry that reference.
- Job Cards preserve external Sales Order references, specification version/snapshot, planned quantity/unit and material-readiness state.
- A zero WIP balance is created in the Job Card transaction. This removes the concurrent first-receipt insert race for Job Cards created through the service. WIP receipts require a recorded Corrugation stage; issues require a material-ready Job Card.
- Production stage records are dated by actual operation date and retain machine, shift, authenticated operator, input/output/wastage and unit.
- Corrugated WIP uses one combined balance per Job Card. Receipts and printing/slotting issues create separate movement rows; issue and reversal operations use a pessimistic row lock and reject negative balances.
- WIP reversals are append-only, reasoned and audited. A receipt reversal is rejected if its quantity is unavailable; all WIP reversals are blocked after Printing/Slotting is recorded because combined WIP does not attribute downstream consumption to individual receipts. An original movement cannot be reversed twice or a reversal reversed again.
- Stage routing checks for the preceding standard stage record. Printing/slotting is a combined stage and gluing follows directly.
- Bundles enforce 25 boxes per bundle, reject integer-overflowing counts and cannot be recorded before Pasting/Gluing is recorded.
- Rework records preserve original Job Card, defect/hold reference, quantity, pass number and external Quality disposition reference; rework units must match the Job Card unit.
- Service writes record audit events. Production lifecycle conflicts map to HTTP 409; missing Job Cards/movements map to HTTP 404; invalid request values map to HTTP 400.
- REST API: create/list Job Cards, mark material readiness, receive/issue/read/reverse corrugated WIP, create/list stage runs, create/list bundles, create/list rework and read daily output by actual operation date (totals grouped by stage and unit).
- Production permissions are seeded to ADMIN only. No employee/inspector/operator permissions were silently granted.

## Verification status

- GitHub Actions Production Management CI runs #10 and #11 passed the unit-test stage; all 8 ProductionRulesTest cases passed, but the PostgreSQL tests were skipped because the workflow used mismatched environment-variable names.
- Run [#19](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50765034598) passed against disposable PostgreSQL 19: Flyway applied V1, V4 and V5; the migration test passed; all 6 Employee integration tests and all 8 ProductionRulesTest cases passed (20 tests total, zero skipped).
- The first Production service integration run exposed a test-startup ordering issue: its Spring context queried roles before the disposable schema had been migrated. The Production integration test now explicitly migrates the disposable schema in `@BeforeAll` before Spring context startup and cleans its fixture tables/accounts after each test to avoid cross-suite foreign-key interference.
- Run [#87](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50767871190) compiled and executed the suite: the 9 domain tests, migration test and 6 Employee integration tests passed; 4 Production integration tests failed because their test Job Card numbers exceeded the 40-character schema limit. Those fixtures have been shortened. Latest run [#89](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50768114117) is queued and must verify the WIP reversal, daily output and permission-denial integration tests before those are claimed as passing.
- The workflow now uses actions/checkout@v5 and actions/setup-java@v5. Flyway remains disabled by default in the application; no local or production database was touched.
- No local or production database was touched. Application Flyway remains disabled by default.

## Known limitations / next engineering work

1. Confirm the corrected CI run executes the Flyway migration and Spring Boot integration suites with zero skips for the PostgreSQL-dependent tests.
2. Confirm the authenticated API permission-denial and daily output integration tests pass; add further response-mapping tests if CI exposes gaps.
3. Stage routing checks that a preceding stage exists but does not yet model quantity lineage across partial stage runs or audited bypass exceptions.
4. Add Job Card completion only after Quality exposes a stable clearance/read contract. Production must not write Quality outcomes.
5. Bundle count is fixed at 25 boxes per bundle, but bundled quantity is not yet reconciled against the preceding Pasting/Gluing output; this requires agreed production quantity semantics.
6. Validate quantity units and machine/shift/employee references when owning modules are integrated. They are intentionally external references today.
7. Production Flutter screens remain gated by the existing Windows/Android client POC. Do not create the production Flutter project until physical QR scanner, printer, encrypted storage, offline recovery and installer checks pass on representative hardware; then integrate Production screens under the agreed shared-client process.
8. Resolve migration ordering when merging module branches: this branch adds V4 and V5 while parallel branches independently used migration versions. Do not merge blindly; reconcile versions in the integration branch.
9. Schedule entries and detailed job costing are not implemented in this increment.

## Files

- Design: `docs/superpowers/specs/2026-12-21-production-management-design.md`
- Plan: `docs/superpowers/plans/2026-12-21-production-management.md`
- Migration: `apps/api/src/main/resources/db/migration/V4__production_management.sql`
- WIP reversal migration: `apps/api/src/main/resources/db/migration/V5__production_wip_reversal.sql`
- Domain test: `apps/api/src/test/java/com/factoryerp/production/domain/ProductionRulesTest.java`
- PostgreSQL integration test: `apps/api/src/test/java/com/factoryerp/production/integration/ProductionManagementIntegrationTest.java`
- CI: `.github/workflows/production-management-ci.yml`
