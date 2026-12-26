# Production Management — Handover

**Current source branch:** `integration/full-erp-source-consolidation`  
**Base integration branch:** `integration/full-erp`  
**Status:** Production backend and POC are integrated with Warehouse, Quality and Sales reference contracts. Source and tests are committed; the current consolidated integration changes remain unverified because tests/builds are intentionally deferred.

## Implemented

- Additive PostgreSQL V4 migration creates Job Cards, combined corrugated WIP balance and movement ledger, stage records, bundle records, rework records and Admin-only Production permissions.
- V5 adds a self-reference and unique partial index so each original WIP movement can have at most one linked reversal; a database check ensures only REVERSAL movements carry that reference.
- New Job Cards resolve an authoritative Sales Order and its currently selected immutable Box Specification version through the Sales-owned read contract. Production stores scalar Sales IDs plus the canonical order number, version label and specification snapshot. Existing Job Cards retain their legacy string references and are not silently backfilled.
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
4. Final Job Card completion now consumes the Quality-owned latest-per-box disposition read contract. Completion is blocked until every registered finished box linked to the Job Card has latest disposition APPROVED; no boxes, uninspected, HELD or REJECTED boxes block completion. Warehouse also rejects any new finished-box receipt after completion.
5. Bundle count is fixed at 25 boxes per bundle, but bundled quantity is not yet reconciled against the preceding Pasting/Gluing output; this requires agreed production quantity semantics.
6. Validate quantity units and machine/shift/employee references when owning modules are integrated. They are intentionally external references today.
7. Production Flutter screens are present in the shared Flutter POC and now select Sales Orders directly. They remain POC source and have not been physically validated on Windows/Android; production packaging still depends on the shared client/hardware gates.
8. The consolidated integration branch uses V19 for the additive Production-to-Sales scalar links. Do not transplant isolated module migrations or renumber migrations independently.
9. Schedule entries and detailed job costing are not implemented in this increment.

## Files

- Design: `docs/superpowers/specs/2026-12-21-production-management-design.md`
- Plan: `docs/superpowers/plans/2026-12-21-production-management.md`
- Migration: `apps/api/src/main/resources/db/migration/V4__production_management.sql`
- WIP reversal migration: `apps/api/src/main/resources/db/migration/V5__production_wip_reversal.sql`
- Domain test: `apps/api/src/test/java/com/factoryerp/production/domain/ProductionRulesTest.java`
- PostgreSQL integration test: `apps/api/src/test/java/com/factoryerp/production/integration/ProductionManagementIntegrationTest.java`
- CI: `.github/workflows/production-management-ci.yml`


## 2026-12-25 — Sales Order → Production Job Card integration

**Source checkpoint:** [267c959](https://github.com/mittalshaurya/-factory-management-erp/commit/267c95916e40fb3a7f83c3c34cf7a2e98ab7ce87)

- Consolidated branch: `integration/full-erp`.
- Added V19 `V19__production_sales_order_links.sql` with nullable scalar `sales_order_id` and `sales_box_specification_version_id` columns plus a paired-nullability check and Sales Order index.
- No cross-module foreign keys were added. Existing Job Cards retain their prior `sales_order_reference`, `specification_version` and `specification_snapshot` values; their new IDs remain NULL. No guessed backfill was run.
- Added the read-only `SalesOrderProductionLookup` contract and Sales-owned adapter. Production does not query Sales tables directly.
- `GET /api/production/sales-orders` supplies the Sales Order number, customer, current selected immutable Box Specification version, quantity/unit, due date and current status to users who can manage Job Cards.
- `POST /api/production/job-cards` now requires a Sales Order ID and planned quantity. Production derives the canonical order number, specification version, immutable JSON snapshot and quantity unit from Sales; the client cannot submit or forge these values.
- One Sales Order may have multiple Job Cards. No aggregate Job Card quantity cap was introduced because the approved records do not define allocation/overproduction rules. The current Sales lifecycle only has DRAFT; no additional release/confirmation gate was invented.
- A Job Card keeps the exact specification version snapshot selected when it was created. Later Sales amendments do not rewrite existing Production records.
- Updated the Production Flutter POC to select an existing Sales Order and show its customer, specification version, ordered quantity/unit and due date. Manual specification snapshot and unit entry were removed from Job Card creation.
- Added PostgreSQL integration coverage for one-order-to-many-Job-Cards, snapshot retention and unknown Sales Order rejection, plus Flutter model tests. Tests were not run.
- No Java build, Flutter analyze/test/build, migration application, local/factory database change or deployment was run. Commits use `[skip ci]`; no passing CI status is claimed.
 

## 2026-12-25 — Sales amendments flag linked Production Job Cards

**Source checkpoint:** [af6b12c](https://github.com/mittalshaurya/-factory-management-erp/commit/af6b12cf62b2c9181d53aef5f957e899e6caa191)

- The approved Sales workflow requires every Sales Order amendment after Job Card creation to preserve the original production basis and flag affected jobs for Production review.
- Added V20 review fields: revision at Job Card creation, latest reviewed revision, pending revision, review-required flag, review timestamp/actor and review note.
- Added the Sales-to-Production `ProductionSalesOrderChangePort`. Sales calls it inside the Sales Order amendment transaction; Production owns the adapter and updates only its Job Card review metadata.
- Every linked Job Card is flagged for the amended revision and receives an audit event. Multiple amendments before review update the pending revision to the latest while each amendment remains in the central audit history.
- Existing Job Cards without scalar Sales IDs are also matched by a normalized exact legacy `sales_order_reference` equal to the previous or current Sales Order number. They are flagged without backfilling or rewriting their identifiers/snapshots.
- Production managers can acknowledge review with a note. This clears the pending flag and records the reviewed revision, actor and note; it does not change the Job Card quantity or original specification snapshot.
- Production Flutter POC displays the pending revision and offers the review acknowledgement action.
- Added PostgreSQL integration test source for multiple linked Job Cards, legacy-reference matching, snapshot preservation and review acknowledgement. Tests were not run.
- No build, migration application, database change or deployment was run. Commits use `[skip ci]`; no passing CI status is claimed.


## 2026-12-26 — Final Job Card completion requires Quality approval

- User-approved workflow: Job Cards continue to be updated as Production stage runs are recorded. Stage history and `IN_PROGRESS` status remain visible during execution; final completion is a separate action.
- Added `ProductionJobCardQualityLookup` as a read-only Quality → Production contract and `QualityProductionJobCardCompletionAdapter` as the Quality-owned implementation. It counts every individually identified finished box for the Job Card and reads the latest immutable Quality inspection by inspection timestamp (UUID tie-break).
- `POST /api/production/job-cards/{id}/complete` uses the existing `production:job-cards:manage` permission. Production marks its own Job Card `COMPLETED` and audits the event only when every Production-bundled box has been registered by Warehouse and every registered box's latest Quality disposition is `APPROVED`.
- No finished bundles, incomplete Warehouse registration against the total Production bundle count, uninspected boxes, latest `HELD`, latest `REJECTED`, or material not ready blocks final completion. The error reports expected versus registered box counts or the total/approved/pending/held/rejected Quality counts.
- Production locks the Job Card row during stage recording, bundle recording and final completion. Bundles can be recorded only while the Job Card is `IN_PROGRESS`, and the domain rejects final completion from any state other than `IN_PROGRESS`. Warehouse uses the same Job Card lock while receiving finished boxes and now rejects receipts after `COMPLETED`, preventing bundles or boxes from being added after the final Quality gate.
- Quality continues to own inspection history/dispositions; Warehouse continues to own finished-box identities and stock; Production alone owns Job Card status. No new schema, migration, permission or role grant was introduced.
- Added unit-test source for no boxes, incomplete box registration, uninspected boxes, HELD, REJECTED and all-approved completion, Job Card state transitions, plus Warehouse rejection of post-completion finished-box receipts. Tests/builds/CI remain unrun under the current CI deferral. No migration or deployment occurred.
- The Production Flutter POC now exposes a separate Complete Job Card action to managers for `IN_PROGRESS` jobs, confirms the all-boxes Quality rule before submitting, refreshes the Job Card after success and displays server conflict details when approval is incomplete. Added API-client test source for the completion request and Hindi labels.

## Maintenance machine availability integration (2026-12-26)

- Production stage recording now checks the Maintenance-owned breakdown status through `MaintenanceMachineAvailabilityLookup`; any breakdown not `CLOSED` blocks a stage against that machine.
- Maintenance reporting and Production stage recording share a transaction-scoped advisory lock keyed by normalized machine reference, preventing a new breakdown report from racing a stage write.
- A passing Maintenance machine test closes the breakdown; a failed test leaves it open. Production does not write Maintenance state.
- Legacy stage submissions without a machine reference remain compatible and cannot be checked against Maintenance until a machine reference is supplied.
- V23 return-created replacement QR boxes retain the original Job Card reference for traceability, but the Quality completion lookup and Warehouse Production-output reconciliation exclude those return-created boxes/batches from the original bundle total.

## 2026-12-26 — Sales Order cancellation holds

- Added the Production-owned cancellation adapter. It locks all linked Job Cards, detects whether Production has started from Job Card status/stage/WIP history, records each cancellation hold reference and sets non-completed Job Cards to CANCELLED.
- Completed Job Cards retain their historical COMPLETED state but receive the hold reference. Existing corrugated WIP balance is marked with the same cancellation reference; WIP receive, issue and reversal are blocked while held.
- Warehouse material issue now takes the Production Job Card row lock and checks the cancellation reference, preventing a material issue racing with Sales cancellation. Stage, bundle, material-ready and rework paths retain their existing Job Card state guards.
- WIP quantity and historical movements are preserved. V26 adds Production Manager disposition and module-owned hold resolution; explicit buffer WIP transfers between Job Cards use paired ADJUSTMENT movements. Raw-material consumption and unused-material reconciliation remain open.
- Source and integration-test updates are unverified; no tests, builds, migration application or deployment occurred.

## 2026-12-26 — Sales Order cancellation requires Production Manager decision

- Sales cancellation no longer automatically changes a linked Job Card to CANCELLED.
- All linked Job Cards and WIP are paused while the Production Manager decides either to stop the job and transfer eligible existing WIP/finished goods into general buffer stock, or continue production as general buffer stock.
- The same rule applies before and after Production starts. A cancelled Sales Order is never an active allocation target for the Job Card's output.
- Current source change keeps the Job Card's prior status and stores the cancellation reference; stage, bundle, rework, material-ready and completion writes are blocked while the decision is pending.
- V26 adds the manager decision endpoint. STOP cancels non-completed Job Cards; CONTINUE preserves their prior status. Both mark Job Cards/WIP as buffer stock and clear the temporary Production hold. Warehouse/Dispatch resolution is coordinated in the same transaction. Raw-material issue reconciliation and cross-Job-Card buffer-WIP reuse remain incomplete.

- Dedicated `PRODUCTION_MANAGER` role and `production:sales-order-cancellation:decide` permission are added; no account is automatically assigned. Admin must assign the authorised Production Manager account.
- Job Card API now exposes `bufferStock` and `cancellationHoldId`. The Production POC presents the two disposition choices only to accounts with the dedicated permission.

## 2026-12-26 — BOM planning, material issue control and buffer WIP reuse

- Production Job Card creation now requires an active mapped Finished Good item (base unit BOX) and a non-empty BOM in the selected immutable Box Specification version.
- Planned Job Card quantity is finished boxes (BOX); corrugated-sheet WIP, stage movements and buffer transfers remain in SHEETS. These are separate units in the existing model: `planned_quantity` is the finished-box count and `quantity_unit` is the corrugated WIP unit. No schema change is used to conflate them.
- `GET /api/production/job-cards/{id}/material-plan` calculates planned Raw Material quantities from BOM quantity-per-finished-box × planned Job Card box quantity. It compares planned quantities with net Warehouse issues after linked reversals and revalidates active Raw Material classification/base unit.
- Warehouse rejects issue of any Raw Material not in the Job Card BOM and rejects issue quantities above the remaining BOM requirement. Production cannot confirm Material Ready until each BOM line is fully issued and no line is over-issued.
- Net issued quantity is not represented as actual consumption. Actual per-item consumption and unused-material reconciliation are not implemented yet.
- Added explicit buffer Corrugated WIP transfer between Job Cards. Only a source Job Card designated as buffer stock can transfer; destination must be open, source/destination units must match, and both cancellation holds must be clear. The transfer creates paired immutable ADJUSTMENT movements with a shared transfer reference. Printing/Slotting can use transferred WIP without requiring a new Corrugation stage on the destination Job Card.
- Transfer endpoint: `POST /api/production/job-cards/{sourceId}/buffer-wip-transfers`, protected by `production:wip:buffer-transfer`, granted to the dedicated Production Manager role in V26.
